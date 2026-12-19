import { Injectable } from '@nestjs/common';
import { InjectConnection, InjectModel } from '@nestjs/sequelize';
import { Op, type Transaction } from 'sequelize';
import type { Sequelize } from 'sequelize-typescript';

import { AppError } from '../../common/errors/app-error';
import { CryptoService } from '../../common/crypto/crypto.service';
import { TimeService } from '../../common/time/time.service';
import {
  Interest,
  Photo,
  Preference,
  Profile,
  ProfileSensitive,
  User,
  UserInterest,
} from '../../database/models';
import { profileCompleteness } from './completeness';
import type {
  InterestDto,
  PreferencesDto,
  ProfileResponse,
  SetInterestsDto,
  UpdateProfileDto,
} from './profiles.dto';
import type { Religion } from './vocabulary';

@Injectable()
export class ProfilesService {
  constructor(
    @InjectConnection() private readonly sequelize: Sequelize,
    @InjectModel(User) private readonly users: typeof User,
    @InjectModel(Profile) private readonly profiles: typeof Profile,
    @InjectModel(ProfileSensitive) private readonly sensitive: typeof ProfileSensitive,
    @InjectModel(Preference) private readonly preferences: typeof Preference,
    @InjectModel(Interest) private readonly interests: typeof Interest,
    @InjectModel(UserInterest) private readonly userInterests: typeof UserInterest,
    @InjectModel(Photo) private readonly photos: typeof Photo,
    private readonly crypto: CryptoService,
    private readonly time: TimeService,
  ) {}

  async getMine(userId: string): Promise<ProfileResponse> {
    const user = await this.users.findByPk(userId, {
      include: [
        { model: Profile, required: true },
        { model: ProfileSensitive, required: true },
        { model: Interest, through: { attributes: [] } },
      ],
    });
    if (!user?.profile || !user.sensitive) throw new AppError('NOT_FOUND', 'Profile not found');
    return this.toResponse(user, user.profile, user.sensitive, user.interests ?? []);
  }

  async update(userId: string, dto: UpdateProfileDto): Promise<ProfileResponse> {
    if (dto.dateOfBirth !== undefined) {
      throw new AppError('IMMUTABLE_FIELD', 'Date of birth cannot be changed; contact support', {
        field: 'dateOfBirth',
      });
    }

    await this.sequelize.transaction(async (transaction) => {
      const profile = await this.profiles.findByPk(userId, { transaction, lock: transaction.LOCK.UPDATE });
      if (!profile) throw new AppError('NOT_FOUND', 'Profile not found');

      profile.set({
        ...(dto.firstName !== undefined && { firstName: dto.firstName }),
        ...(dto.sex !== undefined && { sex: dto.sex }),
        ...(dto.seeking !== undefined && { seeking: dto.seeking }),
        ...(dto.intent !== undefined && { intent: dto.intent }),
        ...(dto.bio !== undefined && { bio: dto.bio || null }),
      });
      await this.updateSensitive(userId, dto, transaction);
      await this.refreshCompleteness(profile, transaction);
    });

    return this.getMine(userId);
  }

  listInterests(): Promise<InterestDto[]> {
    return this.interests.findAll({
      where: { active: true },
      attributes: ['id', 'slug', 'name', 'category', 'emoji'],
      order: [
        ['category', 'ASC'],
        ['sortOrder', 'ASC'],
        ['name', 'ASC'],
      ],
      raw: true,
    });
  }

  async setInterests(userId: string, dto: SetInterestsDto): Promise<InterestDto[]> {
    const found = await this.interests.findAll({
      where: { id: { [Op.in]: dto.interestIds }, active: true },
      attributes: ['id', 'slug', 'name', 'category', 'emoji'],
    });
    if (found.length !== dto.interestIds.length) {
      const known = new Set(found.map((i) => i.id));
      throw new AppError('VALIDATION_FAILED', 'Unknown interests', {
        unknownIds: dto.interestIds.filter((id) => !known.has(id)),
      });
    }

    await this.sequelize.transaction(async (transaction) => {
      await this.userInterests.destroy({ where: { userId }, transaction });
      await this.userInterests.bulkCreate(
        dto.interestIds.map((interestId) => ({ userId, interestId })),
        { transaction },
      );
      const profile = await this.profiles.findByPk(userId, { transaction, lock: transaction.LOCK.UPDATE });
      if (profile) await this.refreshCompleteness(profile, transaction);
    });

    return found.map((i) => ({ id: i.id, slug: i.slug, name: i.name, category: i.category, emoji: i.emoji }));
  }

  async getPreferences(userId: string): Promise<PreferencesDto> {
    const prefs = await this.preferences.findByPk(userId);
    if (!prefs) throw new AppError('NOT_FOUND', 'Preferences not found');
    return toPreferencesDto(prefs);
  }

  async setPreferences(userId: string, dto: PreferencesDto): Promise<PreferencesDto> {
    if (dto.ageMin > dto.ageMax) {
      throw new AppError('VALIDATION_FAILED', 'ageMin must not exceed ageMax', {
        ageMin: dto.ageMin,
        ageMax: dto.ageMax,
      });
    }
    const [prefs] = await this.preferences.upsert({ userId, ...dto }, { returning: true });
    return toPreferencesDto(prefs);
  }

  /** Re-scores completeness. Call after profile, interest or photo changes. */
  async refreshCompleteness(profile: Profile, transaction?: Transaction): Promise<void> {
    const [interestCount, approvedPhotoCount] = await Promise.all([
      this.userInterests.count({ where: { userId: profile.userId }, transaction }),
      this.photos.count({
        where: { userId: profile.userId, kind: 'profile', status: 'approved', deletedAt: null },
        transaction,
      }),
    ]);
    profile.completeness = profileCompleteness({
      firstName: profile.firstName,
      sex: profile.sex,
      seeking: profile.seeking,
      intent: profile.intent,
      bio: profile.bio,
      interestCount,
      approvedPhotoCount,
    });
    await profile.save({ transaction });
  }

  private async updateSensitive(
    userId: string,
    dto: UpdateProfileDto,
    transaction: Transaction,
  ): Promise<void> {
    const changes: Partial<ProfileSensitive> = {};
    if (dto.religion !== undefined) {
      changes.religionEnc = this.crypto.encryptNullable(dto.religion);
      changes.religionBidx = dto.religion === null ? null : this.crypto.blindIndex('religion', dto.religion);
    }
    if (dto.nationality !== undefined) {
      changes.nationalityEnc = this.crypto.encryptNullable(dto.nationality);
      changes.nationalityBidx =
        dto.nationality === null ? null : this.crypto.blindIndex('nationality', dto.nationality);
    }
    if (dto.showReligion !== undefined) changes.showReligion = dto.showReligion;
    if (dto.showNationality !== undefined) changes.showNationality = dto.showNationality;
    if (Object.keys(changes).length > 0)
      await this.sensitive.update(changes, { where: { userId }, transaction });
  }

  private toResponse(user: User, p: Profile, s: ProfileSensitive, interests: Interest[]): ProfileResponse {
    return {
      userId: user.id,
      status: user.status,
      verified: user.verifiedAt !== null,
      firstName: p.firstName,
      dateOfBirth: user.dateOfBirth,
      age: this.time.ageOf(user.dateOfBirth, user.timeZone),
      timeZone: user.timeZone,
      sex: p.sex,
      seeking: p.seeking,
      intent: p.intent,
      bio: p.bio,
      city: p.city,
      religion: this.crypto.decryptNullable(s.religionEnc) as Religion | null,
      nationality: this.crypto.decryptNullable(s.nationalityEnc),
      showReligion: s.showReligion,
      showNationality: s.showNationality,
      interests: interests.map((i) => ({
        id: i.id,
        slug: i.slug,
        name: i.name,
        category: i.category,
        emoji: i.emoji,
      })),
      completeness: p.completeness,
    };
  }
}

function toPreferencesDto(p: Preference): PreferencesDto {
  return {
    ageMin: p.ageMin,
    ageMax: p.ageMax,
    maxDistanceKm: p.maxDistanceKm,
    sexes: p.sexes,
    nationalities: p.nationalities,
    religions: p.religions as Religion[],
  };
}
