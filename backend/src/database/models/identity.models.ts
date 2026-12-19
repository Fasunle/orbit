import type { CreationOptional, InferAttributes, InferCreationAttributes, NonAttribute } from 'sequelize';
import {
  BelongsTo,
  BelongsToMany,
  Column,
  DataType,
  Default,
  ForeignKey,
  HasOne,
  Model,
  PrimaryKey,
  Table,
} from 'sequelize-typescript';

// Circular imports are safe: associations resolve their targets lazily.
import { Interest, Location, Preference, Profile, ProfileSensitive, UserInterest } from './profile.models';
import { Wallet } from './wallet.models';

export const USER_STATUSES = ['pending', 'active', 'suspended', 'banned', 'deleted'] as const;
export type UserStatus = (typeof USER_STATUSES)[number];

@Table({ tableName: 'users' })
export class User extends Model<InferAttributes<User>, InferCreationAttributes<User>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @Column(DataType.TEXT) phone!: string | null;
  @Column(DataType.DATE) phoneVerifiedAt!: Date | null;
  @Column(DataType.CITEXT) email!: CreationOptional<string | null>;
  @Column(DataType.TEXT) googleSub!: CreationOptional<string | null>;
  @Column(DataType.TEXT) appleSub!: CreationOptional<string | null>;
  @Default('pending') @Column(DataType.TEXT) status!: CreationOptional<UserStatus>;
  /** Calendar date (`YYYY-MM-DD`), not an instant. */
  @Column(DataType.DATEONLY) dateOfBirth!: string;
  /** IANA zone for this user's calendar logic (age, "today"). See src/common/time. */
  @Default('Africa/Lagos') @Column(DataType.TEXT) timeZone!: CreationOptional<string>;
  @Column(DataType.TEXT) termsVersion!: string;
  @Column(DataType.DATE) termsAcceptedAt!: Date;
  @Column(DataType.TEXT) privacyVersion!: string;
  @Column(DataType.DATE) privacyAcceptedAt!: Date;
  @Column(DataType.TEXT) referralCode!: string;
  @Column(DataType.DATE) verifiedAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) lastActiveAt!: CreationOptional<Date | null>;
  /** Auto-hidden by safety rules until reviewed. */
  @Column(DataType.DATE) hiddenAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) override deletedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;

  @HasOne(() => Profile) profile?: NonAttribute<Profile>;
  @HasOne(() => ProfileSensitive) sensitive?: NonAttribute<ProfileSensitive>;
  @HasOne(() => Preference) preference?: NonAttribute<Preference>;
  @HasOne(() => Location) location?: NonAttribute<Location>;
  @HasOne(() => Wallet) wallet?: NonAttribute<Wallet>;
  @BelongsToMany(() => Interest, () => UserInterest) interests?: NonAttribute<Interest[]>;
}

@Table({ tableName: 'sessions', updatedAt: false })
export class Session extends Model<InferAttributes<Session>, InferCreationAttributes<Session>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  /** All sessions created by rotating one login share a family. */
  @Column(DataType.UUID) familyId!: string;
  @Column(DataType.TEXT) deviceId!: string;
  @Column(DataType.TEXT) refreshTokenHash!: string;
  @Column(DataType.TEXT) userAgent!: string | null;
  @Column(DataType.INET) ip!: string | null;
  @Column(DataType.DATE) expiresAt!: Date;
  @Column(DataType.DATE) rotatedAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) revokedAt!: CreationOptional<Date | null>;
  @Column(DataType.TEXT) revokedReason!: CreationOptional<string | null>;
  declare createdAt: CreationOptional<Date>;

  @BelongsTo(() => User) user?: NonAttribute<User>;
}

@Table({ tableName: 'otp_codes', updatedAt: false })
export class OtpCode extends Model<InferAttributes<OtpCode>, InferCreationAttributes<OtpCode>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @Column(DataType.TEXT) phone!: string;
  @Column(DataType.TEXT) codeHash!: string;
  @Default(0) @Column(DataType.SMALLINT) attempts!: CreationOptional<number>;
  @Column(DataType.DATE) expiresAt!: Date;
  @Column(DataType.DATE) consumedAt!: CreationOptional<Date | null>;
  @Column(DataType.INET) ip!: string | null;
  declare createdAt: CreationOptional<Date>;
}

export type AdminRole = 'admin' | 'moderator';

@Table({ tableName: 'admin_users' })
export class AdminUser extends Model<InferAttributes<AdminUser>, InferCreationAttributes<AdminUser>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @Column(DataType.CITEXT) email!: string;
  @Column(DataType.TEXT) passwordHash!: string;
  @Column(DataType.TEXT) role!: AdminRole;
  @Default(true) @Column(DataType.BOOLEAN) active!: CreationOptional<boolean>;
  @Column(DataType.DATE) lastLoginAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

@Table({ tableName: 'admin_audit_log', updatedAt: false })
export class AdminAuditLog extends Model<
  InferAttributes<AdminAuditLog>,
  InferCreationAttributes<AdminAuditLog>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => AdminUser) @Column(DataType.UUID) adminUserId!: string;
  @Column(DataType.TEXT) action!: string;
  @Column(DataType.TEXT) targetType!: string;
  @Column(DataType.TEXT) targetId!: string | null;
  @Default({}) @Column(DataType.JSONB) data!: CreationOptional<Record<string, unknown>>;
  @Column(DataType.INET) ip!: string | null;
  declare createdAt: CreationOptional<Date>;
}
