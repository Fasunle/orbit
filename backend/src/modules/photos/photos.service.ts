import { randomUUID } from 'node:crypto';

import { Injectable, Logger } from '@nestjs/common';
import { InjectConnection, InjectModel } from '@nestjs/sequelize';
import { Op, type Transaction } from 'sequelize';
import type { Sequelize } from 'sequelize-typescript';

import { AppError } from '../../common/errors/app-error';
import { AppConfig } from '../../config/app-config';
import { Photo, Profile, User } from '../../database/models';
import { MediaProvider } from '../../integrations/media/media.provider';
import { RateLimiter } from '../../redis/rate-limiter';
import { ProfilesService } from '../profiles/profiles.service';
import { SettingsService } from '../settings/settings.service';
import { MediaJobs } from './media.jobs';
import type { ConfirmUploadDto, PhotoResponse, UploadSignatureResponse } from './photos.dto';

/** Cloudinary rejects upload signatures older than this, so reservations can be purged after it. */
const CLOUDINARY_SIGNATURE_MAX_AGE_MS = 60 * 60 * 1000;

/**
 * Profile photos. Flow: reserve (signed upload ticket) → client uploads to Cloudinary →
 * confirm with the upload response → background moderation decides the status.
 */
@Injectable()
export class PhotosService {
  private readonly logger = new Logger(PhotosService.name);

  constructor(
    @InjectConnection() private readonly sequelize: Sequelize,
    @InjectModel(Photo) private readonly photos: typeof Photo,
    @InjectModel(User) private readonly users: typeof User,
    @InjectModel(Profile) private readonly profiles: typeof Profile,
    private readonly media: MediaProvider,
    private readonly jobs: MediaJobs,
    private readonly settings: SettingsService,
    private readonly limiter: RateLimiter,
    private readonly profilesService: ProfilesService,
    private readonly config: AppConfig,
  ) {}

  async createUploadSignature(userId: string): Promise<UploadSignatureResponse> {
    await this.limiter.consume(
      {
        name: 'photos:upload',
        limit: await this.settings.get('photos.uploads_per_hour'),
        windowSeconds: 3600,
      },
      userId,
    );
    const max = await this.settings.get('photos.max');

    const photo = await this.sequelize.transaction(async (transaction) => {
      // Serialise reservations per user so two parallel requests can't both take the last slot.
      await this.users.findByPk(userId, { attributes: ['id'], transaction, lock: transaction.LOCK.UPDATE });
      await this.purgeAbandoned(userId, transaction);

      const used = await this.photos.count({
        where: {
          userId,
          kind: 'profile',
          deletedAt: null,
          status: { [Op.ne]: 'rejected' },
          [Op.or]: [{ uploadedAt: { [Op.ne]: null } }, { uploadExpiresAt: { [Op.gt]: new Date() } }],
        },
        transaction,
      });
      if (used >= max) {
        throw new AppError('PHOTO_LIMIT_REACHED', `You can have at most ${max} photos`, { max });
      }

      const id = randomUUID();
      return this.photos.create(
        {
          id,
          userId,
          kind: 'profile',
          publicId: this.publicIdFor(userId, id),
          uploadExpiresAt: new Date(Date.now() + this.config.get('MEDIA_UPLOAD_TTL_SECONDS') * 1000),
        },
        { transaction },
      );
    });

    return {
      photoId: photo.id,
      upload: this.media.signImageUpload({ publicId: photo.publicId, tags: ['profile'] }),
      maxBytes: this.config.get('MEDIA_MAX_UPLOAD_BYTES'),
    };
  }

  async confirmUpload(userId: string, photoId: string, dto: ConfirmUploadDto): Promise<PhotoResponse> {
    const photo = await this.findOwned(userId, photoId);

    if (photo.uploadedAt) {
      // Idempotent retry of the same confirmation.
      if (photo.version === dto.version && photo.publicId === dto.public_id) return this.toResponse(photo);
      throw new AppError('CONFLICT', 'This photo was already confirmed');
    }
    if (dto.public_id !== photo.publicId) {
      throw new AppError('UPLOAD_INVALID', 'Upload does not match this photo', { field: 'public_id' });
    }
    if (
      !this.media.isAuthenticUpload({
        publicId: dto.public_id,
        version: dto.version,
        signature: dto.signature,
      })
    ) {
      throw new AppError('UPLOAD_INVALID', 'Upload signature is invalid', { field: 'signature' });
    }
    const maxBytes = this.config.get('MEDIA_MAX_UPLOAD_BYTES');
    if (dto.bytes > maxBytes) {
      await this.discard(photo);
      throw new AppError('UPLOAD_INVALID', 'Photo is too large', { maxBytes, bytes: dto.bytes });
    }

    const confirmed = await this.sequelize.transaction(async (transaction) => {
      const nextPosition = await this.nextPosition(userId, transaction);
      const [count, rows] = await this.photos.update(
        {
          version: dto.version,
          assetId: dto.asset_id ?? null,
          format: dto.format,
          width: dto.width,
          height: dto.height,
          sizeBytes: dto.bytes,
          uploadedAt: new Date(),
          uploadExpiresAt: null,
          status: 'pending',
          position: nextPosition,
        },
        { where: { id: photo.id, uploadedAt: null, deletedAt: null }, returning: true, transaction },
      );
      if (count === 0) throw new AppError('CONFLICT', 'This photo was already confirmed');
      return rows[0];
    });

    await this.jobs.moderatePhoto(confirmed.id);
    return this.toResponse(confirmed);
  }

  async list(userId: string): Promise<PhotoResponse[]> {
    const photos = await this.photos.findAll({
      where: { userId, kind: 'profile', deletedAt: null, uploadedAt: { [Op.ne]: null } },
      order: [
        ['position', 'ASC NULLS LAST'],
        ['createdAt', 'ASC'],
      ],
    });
    return photos.map((p) => this.toResponse(p));
  }

  async reorder(userId: string, photoIds: string[]): Promise<PhotoResponse[]> {
    await this.sequelize.transaction(async (transaction) => {
      const current = await this.orderable(userId, transaction);
      const currentIds = new Set(current.map((p) => p.id));
      if (photoIds.length !== currentIds.size || !photoIds.every((id) => currentIds.has(id))) {
        throw new AppError('VALIDATION_FAILED', 'photoIds must list every photo exactly once', {
          expected: [...currentIds],
        });
      }
      await this.assignPositions(userId, photoIds, transaction);
    });
    return this.list(userId);
  }

  async remove(userId: string, photoId: string): Promise<void> {
    await this.sequelize.transaction(async (transaction) => {
      const user = await this.users.findByPk(userId, { transaction, lock: transaction.LOCK.UPDATE });
      const photo = await this.findOwned(userId, photoId, transaction);

      if (user?.status === 'active' && photo.status === 'approved') {
        const min = await this.settings.get('photos.min_live');
        const approved = await this.photos.count({
          where: { userId, kind: 'profile', status: 'approved', deletedAt: null },
          transaction,
        });
        if (approved - 1 < min) {
          throw new AppError('MIN_PHOTOS_REQUIRED', `A live profile needs at least ${min} approved photos`, {
            min,
          });
        }
      }

      await photo.update({ deletedAt: new Date(), position: null }, { transaction });
      const remaining = await this.orderable(userId, transaction);
      await this.assignPositions(
        userId,
        remaining.map((p) => p.id),
        transaction,
      );
      const profile = await this.profiles.findByPk(userId, { transaction });
      if (profile) await this.profilesService.refreshCompleteness(profile, transaction);
      // The asset goes once the row is committed; the job retries if Cloudinary is unavailable.
      transaction.afterCommit(() =>
        this.jobs
          .destroyAsset(photo.publicId)
          .catch((err: unknown) =>
            this.logger.error(`could not queue destroy for ${photo.id}: ${String(err)}`),
          ),
      );
    });
  }

  toResponse(photo: Photo): PhotoResponse {
    const version = photo.version ?? 1;
    return {
      id: photo.id,
      status: photo.status,
      position: photo.position,
      urls: {
        display: this.media.imageUrl(photo.publicId, version, 'display'),
        thumb: this.media.imageUrl(photo.publicId, version, 'thumb'),
      },
      width: photo.width,
      height: photo.height,
      format: photo.format,
      sizeBytes: photo.sizeBytes,
      rejectionReason: photo.rejectionReason,
      createdAt: photo.createdAt,
    };
  }

  private publicIdFor(userId: string, photoId: string): string {
    return `${this.config.get('CLOUDINARY_FOLDER')}/${this.config.get('NODE_ENV')}/users/${userId}/profile/${photoId}`;
  }

  private async findOwned(userId: string, photoId: string, transaction?: Transaction): Promise<Photo> {
    const photo = await this.photos.findOne({
      where: { id: photoId, userId, kind: 'profile', deletedAt: null },
      transaction,
      lock: transaction ? transaction.LOCK.UPDATE : undefined,
    });
    if (!photo) throw new AppError('NOT_FOUND', 'Photo not found');
    return photo;
  }

  /** Uploaded, not deleted, not rejected: the photos that occupy positions. */
  private orderable(userId: string, transaction: Transaction): Promise<Photo[]> {
    return this.photos.findAll({
      where: {
        userId,
        kind: 'profile',
        deletedAt: null,
        uploadedAt: { [Op.ne]: null },
        status: { [Op.ne]: 'rejected' },
      },
      order: [
        ['position', 'ASC NULLS LAST'],
        ['createdAt', 'ASC'],
      ],
      transaction,
    });
  }

  private async nextPosition(userId: string, transaction: Transaction): Promise<number> {
    const max = await this.photos.max<number | null, Photo>('position', {
      where: { userId, kind: 'profile', deletedAt: null },
      transaction,
    });
    return max === null ? 0 : max + 1;
  }

  /**
   * Positions are unique per user, so clear them first; assigning in place would collide
   * mid-update (a partial unique index can't be deferred).
   */
  private async assignPositions(
    userId: string,
    orderedIds: string[],
    transaction: Transaction,
  ): Promise<void> {
    if (orderedIds.length === 0) return;
    await this.photos.update({ position: null }, { where: { userId, id: orderedIds }, transaction });
    await this.sequelize.query(
      `UPDATE photos AS p SET position = o.ord - 1
       FROM unnest(ARRAY[:ids]::uuid[]) WITH ORDINALITY AS o(id, ord)
       WHERE p.id = o.id AND p.user_id = :userId`,
      { replacements: { ids: orderedIds, userId }, transaction },
    );
  }

  /** Removes the caller's reservations that can no longer be uploaded to. */
  private async purgeAbandoned(userId: string, transaction: Transaction): Promise<void> {
    await this.photos.destroy({
      where: {
        userId,
        uploadedAt: null,
        uploadExpiresAt: { [Op.lt]: new Date(Date.now() - CLOUDINARY_SIGNATURE_MAX_AGE_MS) },
      },
      transaction,
    });
  }

  private async discard(photo: Photo): Promise<void> {
    await photo.update({ deletedAt: new Date(), position: null });
    await this.jobs.destroyAsset(photo.publicId);
  }
}
