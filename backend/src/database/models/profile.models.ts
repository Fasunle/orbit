import type { CreationOptional, InferAttributes, InferCreationAttributes, NonAttribute } from 'sequelize';
import {
  BelongsTo,
  Column,
  DataType,
  Default,
  ForeignKey,
  Model,
  PrimaryKey,
  Table,
} from 'sequelize-typescript';

import { AdminUser, User } from './identity.models';

export const SEXES = ['male', 'female'] as const;
export type Sex = (typeof SEXES)[number];
export const INTENTS = ['dating', 'friendship', 'both'] as const;
export type Intent = (typeof INTENTS)[number];

@Table({ tableName: 'profiles' })
export class Profile extends Model<InferAttributes<Profile>, InferCreationAttributes<Profile>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) firstName!: CreationOptional<string | null>;
  @Column(DataType.TEXT) sex!: CreationOptional<Sex | null>;
  @Default([]) @Column(DataType.ARRAY(DataType.TEXT)) seeking!: CreationOptional<Sex[]>;
  @Column(DataType.TEXT) intent!: CreationOptional<Intent | null>;
  @Column(DataType.STRING(300)) bio!: CreationOptional<string | null>;
  @Column(DataType.TEXT) city!: CreationOptional<string | null>;
  @Default(0) @Column(DataType.SMALLINT) completeness!: CreationOptional<number>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;

  @BelongsTo(() => User) user?: NonAttribute<User>;
}

/** Religion and nationality, encrypted at rest with a blind index for filtering. */
@Table({ tableName: 'profile_sensitive', createdAt: false })
export class ProfileSensitive extends Model<
  InferAttributes<ProfileSensitive>,
  InferCreationAttributes<ProfileSensitive>
> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.BLOB) religionEnc!: CreationOptional<Buffer | null>;
  @Column(DataType.TEXT) religionBidx!: CreationOptional<string | null>;
  @Default(false) @Column(DataType.BOOLEAN) showReligion!: CreationOptional<boolean>;
  @Column(DataType.BLOB) nationalityEnc!: CreationOptional<Buffer | null>;
  @Column(DataType.TEXT) nationalityBidx!: CreationOptional<string | null>;
  @Default(false) @Column(DataType.BOOLEAN) showNationality!: CreationOptional<boolean>;
  declare updatedAt: CreationOptional<Date>;
}

@Table({ tableName: 'interests', timestamps: false })
export class Interest extends Model<InferAttributes<Interest>, InferCreationAttributes<Interest>> {
  @PrimaryKey @Column({ type: DataType.INTEGER, autoIncrement: true }) override id!: CreationOptional<number>;
  @Column(DataType.TEXT) slug!: string;
  @Column(DataType.TEXT) name!: string;
  @Column(DataType.TEXT) category!: string;
  @Column(DataType.TEXT) emoji!: CreationOptional<string | null>;
  @Default(0) @Column(DataType.INTEGER) sortOrder!: CreationOptional<number>;
  @Default(true) @Column(DataType.BOOLEAN) active!: CreationOptional<boolean>;
}

@Table({ tableName: 'user_interests', timestamps: false })
export class UserInterest extends Model<
  InferAttributes<UserInterest>,
  InferCreationAttributes<UserInterest>
> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @PrimaryKey @ForeignKey(() => Interest) @Column(DataType.INTEGER) interestId!: number;
}

@Table({ tableName: 'preferences', createdAt: false })
export class Preference extends Model<InferAttributes<Preference>, InferCreationAttributes<Preference>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Default(18) @Column(DataType.SMALLINT) ageMin!: CreationOptional<number>;
  @Default(99) @Column(DataType.SMALLINT) ageMax!: CreationOptional<number>;
  @Default(50) @Column(DataType.INTEGER) maxDistanceKm!: CreationOptional<number>;
  @Default([]) @Column(DataType.ARRAY(DataType.TEXT)) sexes!: CreationOptional<Sex[]>;
  @Default([]) @Column(DataType.ARRAY(DataType.TEXT)) nationalities!: CreationOptional<string[]>;
  @Default([]) @Column(DataType.ARRAY(DataType.TEXT)) religions!: CreationOptional<string[]>;
  declare updatedAt: CreationOptional<Date>;
}

export type PhotoStatus = 'pending' | 'approved' | 'rejected' | 'in_review';
export type PhotoKind = 'profile' | 'message' | 'selfie';

@Table({ tableName: 'photos' })
export class Photo extends Model<InferAttributes<Photo>, InferCreationAttributes<Photo>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Default('profile') @Column(DataType.TEXT) kind!: CreationOptional<PhotoKind>;
  @Default('pending') @Column(DataType.TEXT) status!: CreationOptional<PhotoStatus>;
  @Column(DataType.SMALLINT) position!: CreationOptional<number | null>;
  @Default('cloudinary') @Column(DataType.TEXT) provider!: CreationOptional<'cloudinary'>;
  /** Server-chosen Cloudinary public id, reserved before the client uploads. */
  @Column(DataType.TEXT) publicId!: string;
  /** Cloudinary version from the verified upload response; null until confirmed. */
  @Column({
    type: DataType.BIGINT,
    get(this: Photo) {
      const raw = this.getDataValue('version') as unknown;
      return raw == null ? null : Number(raw);
    },
  })
  override version!: CreationOptional<number | null>;
  @Column(DataType.TEXT) assetId!: CreationOptional<string | null>;
  @Column(DataType.TEXT) format!: CreationOptional<string | null>;
  @Column(DataType.INTEGER) width!: CreationOptional<number | null>;
  @Column(DataType.INTEGER) height!: CreationOptional<number | null>;
  @Column(DataType.INTEGER) sizeBytes!: CreationOptional<number | null>;
  @Column(DataType.DATE) uploadExpiresAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) uploadedAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) moderatedAt!: CreationOptional<Date | null>;
  @Column(DataType.BOOLEAN) hasFace!: CreationOptional<boolean | null>;
  /** Raw labels from the moderation provider, kept for review and audit. */
  @Column(DataType.JSONB) moderationLabels!: CreationOptional<Array<{
    name: string;
    parentName: string | null;
    confidence: number;
  }> | null>;
  @Column(DataType.TEXT) rejectionReason!: CreationOptional<string | null>;
  @ForeignKey(() => AdminUser) @Column(DataType.UUID) reviewedBy!: CreationOptional<string | null>;
  @Column(DataType.DATE) override deletedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

export type VerificationType = 'selfie' | 'location';
export type VerificationResult = 'pending' | 'passed' | 'failed' | 'review';

@Table({ tableName: 'verifications', updatedAt: false })
export class Verification extends Model<
  InferAttributes<Verification>,
  InferCreationAttributes<Verification>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) type!: VerificationType;
  @Column(DataType.TEXT) result!: VerificationResult;
  @Default({}) @Column(DataType.JSONB) scores!: CreationOptional<Record<string, number>>;
  @Column(DataType.TEXT) providerRef!: CreationOptional<string | null>;
  @Column(DataType.TEXT) reason!: CreationOptional<string | null>;
  @ForeignKey(() => AdminUser) @Column(DataType.UUID) reviewedBy!: CreationOptional<string | null>;
  declare createdAt: CreationOptional<Date>;
}

export interface GeoPoint {
  type: 'Point';
  coordinates: [lng: number, lat: number];
}

/** Rounded (~1 km) location. Never return these coordinates to other users. */
@Table({ tableName: 'locations', createdAt: false })
export class Location extends Model<InferAttributes<Location>, InferCreationAttributes<Location>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.GEOGRAPHY('POINT', 4326)) point!: GeoPoint;
  @Column(DataType.INTEGER) accuracyM!: CreationOptional<number | null>;
  @Column(DataType.CHAR(2)) country!: CreationOptional<string | null>;
  @Column(DataType.CHAR(2)) ipCountry!: CreationOptional<string | null>;
  @Column(DataType.TEXT) city!: CreationOptional<string | null>;
  @Column(DataType.DATE) verifiedAt!: CreationOptional<Date | null>;
  declare updatedAt: CreationOptional<Date>;
}
