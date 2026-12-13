import { Injectable, Logger } from '@nestjs/common';
import { InjectModel } from '@nestjs/sequelize';

import { Photo, Profile } from '../../database/models';
import { FaceProvider } from '../../integrations/face/face.provider';
import { MediaProvider } from '../../integrations/media/media.provider';
import { ProfilesService } from '../profiles/profiles.service';
import { SettingsService } from '../settings/settings.service';
import { MediaJobs } from './media.jobs';
import { decideModeration, type ModerationDecision } from './moderation';

export type ModerationOutcome = ModerationDecision | { status: 'skipped'; reason: string };

/** Runs automated moderation for an uploaded photo (spec 3.3). Idempotent. */
@Injectable()
export class PhotoModerationService {
  private readonly logger = new Logger(PhotoModerationService.name);

  constructor(
    @InjectModel(Photo) private readonly photos: typeof Photo,
    @InjectModel(Profile) private readonly profiles: typeof Profile,
    private readonly media: MediaProvider,
    private readonly face: FaceProvider,
    private readonly settings: SettingsService,
    private readonly profilesService: ProfilesService,
    private readonly jobs: MediaJobs,
  ) {}

  async moderate(photoId: string): Promise<ModerationOutcome> {
    const photo = await this.photos.findByPk(photoId);
    // Deleted, never uploaded, or already decided (e.g. by a retry or an admin): nothing to do.
    if (
      !photo ||
      photo.deletedAt ||
      !photo.uploadedAt ||
      photo.version === null ||
      photo.status !== 'pending'
    ) {
      return { status: 'skipped', reason: 'not pending' };
    }

    const image = await this.media.fetchImage(photo.publicId, photo.version);
    const [labels, faceCount, reject, review] = await Promise.all([
      this.face.detectModerationLabels(image),
      this.face.countFaces(image),
      this.settings.get('moderation.reject_confidence'),
      this.settings.get('moderation.review_confidence'),
    ]);
    const decision = decideModeration(labels, faceCount, { reject, review });

    // Conditional update: a concurrent admin decision wins over the automated one.
    const [updated] = await this.photos.update(
      {
        status: decision.status,
        rejectionReason: decision.reason,
        moderationLabels: labels,
        hasFace: faceCount > 0,
        moderatedAt: new Date(),
        ...(decision.status === 'rejected' && { position: null }),
      },
      { where: { id: photo.id, status: 'pending' } },
    );
    if (updated === 0) return { status: 'skipped', reason: 'decided concurrently' };

    if (decision.status === 'rejected') {
      // Never keep content we refused to host.
      await this.jobs.destroyAsset(photo.publicId);
    }
    if (decision.status !== 'in_review') {
      const profile = await this.profiles.findByPk(photo.userId);
      if (profile) await this.profilesService.refreshCompleteness(profile);
    }
    this.logger.log(`photo ${photo.id} → ${decision.status}`);
    return decision;
  }
}
