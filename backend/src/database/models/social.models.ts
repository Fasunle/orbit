import type { CreationOptional, InferAttributes, InferCreationAttributes, NonAttribute } from 'sequelize';
import {
  BelongsTo,
  Column,
  DataType,
  Default,
  ForeignKey,
  HasMany,
  Model,
  PrimaryKey,
  Table,
} from 'sequelize-typescript';

import { AdminUser, User } from './identity.models';
import { Photo } from './profile.models';

// ───────────────────────────── discovery ─────────────────────────────

/** Today's curated picks, frozen per user per day so a refresh shows the same set. */
@Table({ tableName: 'daily_picks', updatedAt: false })
export class DailyPick extends Model<InferAttributes<DailyPick>, InferCreationAttributes<DailyPick>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @PrimaryKey @Column(DataType.DATEONLY) pickDate!: string;
  @Column(DataType.ARRAY(DataType.UUID)) pickedUserIds!: string[];
  declare createdAt: CreationOptional<Date>;
}

@Table({ tableName: 'passes', updatedAt: false })
export class Pass extends Model<InferAttributes<Pass>, InferCreationAttributes<Pass>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) passedUserId!: string;
  @Column(DataType.DATE) expiresAt!: Date;
  declare createdAt: CreationOptional<Date>;
}

// ───────────────────────────── connections & chat ─────────────────────────────

export type ConnectionStatus = 'pending' | 'accepted' | 'declined' | 'expired' | 'cancelled' | 'unmatched';

@Table({ tableName: 'connection_requests' })
export class ConnectionRequest extends Model<
  InferAttributes<ConnectionRequest>,
  InferCreationAttributes<ConnectionRequest>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) fromUserId!: string;
  @ForeignKey(() => User) @Column(DataType.UUID) toUserId!: string;
  @Default('pending') @Column(DataType.TEXT) status!: CreationOptional<ConnectionStatus>;
  @Default(0) @Column(DataType.INTEGER) coinsSpent!: CreationOptional<number>;
  @Column(DataType.DATE) expiresAt!: Date;
  @Column(DataType.DATE) respondedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;

  @BelongsTo(() => User, 'fromUserId') fromUser?: NonAttribute<User>;
  @BelongsTo(() => User, 'toUserId') toUser?: NonAttribute<User>;
}

@Table({ tableName: 'conversations', updatedAt: false })
export class Conversation extends Model<
  InferAttributes<Conversation>,
  InferCreationAttributes<Conversation>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => ConnectionRequest) @Column(DataType.UUID) connectionRequestId!: string;
  @Default('open') @Column(DataType.TEXT) status!: CreationOptional<'open' | 'closed'>;
  @Column(DataType.TEXT) closedReason!: CreationOptional<
    'unmatched' | 'blocked' | 'deleted' | 'admin' | null
  >;
  @Column(DataType.DATE) closedAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) lastMessageAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;

  @HasMany(() => ConversationMember) members?: NonAttribute<ConversationMember[]>;
}

@Table({ tableName: 'conversation_members', timestamps: false })
export class ConversationMember extends Model<
  InferAttributes<ConversationMember>,
  InferCreationAttributes<ConversationMember>
> {
  @PrimaryKey @ForeignKey(() => Conversation) @Column(DataType.UUID) conversationId!: string;
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.DATE) lastReadAt!: CreationOptional<Date | null>;
  /** Used by the "no links or phone numbers in the first 5 messages" rule. */
  @Default(0) @Column(DataType.INTEGER) messagesSent!: CreationOptional<number>;
}

@Table({ tableName: 'messages', updatedAt: false })
export class Message extends Model<InferAttributes<Message>, InferCreationAttributes<Message>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => Conversation) @Column(DataType.UUID) conversationId!: string;
  @ForeignKey(() => User) @Column(DataType.UUID) senderId!: string;
  /** Client-generated id; unique per sender so retries never duplicate a message. */
  @Column(DataType.TEXT) clientId!: string;
  @Default('text') @Column(DataType.TEXT) kind!: CreationOptional<'text' | 'photo'>;
  @Column(DataType.TEXT) body!: CreationOptional<string | null>;
  @ForeignKey(() => Photo) @Column(DataType.UUID) photoId!: CreationOptional<string | null>;
  @Default(0) @Column(DataType.INTEGER) coinsSpent!: CreationOptional<number>;
  @Default(false) @Column(DataType.BOOLEAN) flagged!: CreationOptional<boolean>;
  @Default([]) @Column(DataType.ARRAY(DataType.TEXT)) flagReasons!: CreationOptional<string[]>;
  @Column(DataType.DATE) override deletedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
}

// ───────────────────────────── safety ─────────────────────────────

@Table({ tableName: 'blocks', updatedAt: false })
export class Block extends Model<InferAttributes<Block>, InferCreationAttributes<Block>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) blockerId!: string;
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) blockedId!: string;
  declare createdAt: CreationOptional<Date>;
}

export type ReportSeverity = 'low' | 'medium' | 'high';

@Table({ tableName: 'reports', updatedAt: false })
export class Report extends Model<InferAttributes<Report>, InferCreationAttributes<Report>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) reporterId!: string;
  @ForeignKey(() => User) @Column(DataType.UUID) reportedUserId!: string;
  @Column(DataType.TEXT) reason!: string;
  @Column(DataType.TEXT) severity!: ReportSeverity;
  @Column(DataType.TEXT) details!: CreationOptional<string | null>;
  @Default([]) @Column(DataType.ARRAY(DataType.UUID)) messageIds!: CreationOptional<string[]>;
  @Default('open') @Column(DataType.TEXT) status!: CreationOptional<
    'open' | 'reviewing' | 'actioned' | 'dismissed'
  >;
  @ForeignKey(() => AdminUser) @Column(DataType.UUID) reviewedBy!: CreationOptional<string | null>;
  @Column(DataType.DATE) reviewedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
}

// ───────────────────────────── growth ─────────────────────────────

@Table({ tableName: 'referrals', updatedAt: false })
export class Referral extends Model<InferAttributes<Referral>, InferCreationAttributes<Referral>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) inviterId!: string;
  @ForeignKey(() => User) @Column(DataType.UUID) inviteeId!: string;
  @Column(DataType.TEXT) source!: 'code' | 'link' | 'share_link';
  @Default('pending') @Column(DataType.TEXT) status!: CreationOptional<'pending' | 'rewarded' | 'rejected'>;
  @Column(DataType.TEXT) rejectReason!: CreationOptional<string | null>;
  @Column(DataType.TEXT) inviteePhoneHash!: CreationOptional<string | null>;
  @Column(DataType.TEXT) inviteeDeviceId!: CreationOptional<string | null>;
  @Column(DataType.INTEGER) rewardCoins!: CreationOptional<number | null>;
  @Column(DataType.DATE) rewardedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
}

@Table({ tableName: 'share_links' })
export class ShareLink extends Model<InferAttributes<ShareLink>, InferCreationAttributes<ShareLink>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) slug!: string;
  @Default(true) @Column(DataType.BOOLEAN) enabled!: CreationOptional<boolean>;
  @Default(0) @Column(DataType.INTEGER) views!: CreationOptional<number>;
  @Default(0) @Column(DataType.INTEGER) signups!: CreationOptional<number>;
  @Column(DataType.TEXT) imageKey!: CreationOptional<string | null>;
  @Column(DataType.TEXT) imageVersion!: CreationOptional<string | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

// ───────────────────────────── notifications ─────────────────────────────

export type DevicePlatform = 'ios' | 'android' | 'web';

@Table({ tableName: 'devices', updatedAt: false })
export class Device extends Model<InferAttributes<Device>, InferCreationAttributes<Device>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) deviceId!: string;
  @Column(DataType.TEXT) platform!: DevicePlatform;
  @Column(DataType.TEXT) fcmToken!: CreationOptional<string | null>;
  @Column(DataType.TEXT) appVersion!: CreationOptional<string | null>;
  @Column(DataType.DATE) lastSeenAt!: CreationOptional<Date>;
  declare createdAt: CreationOptional<Date>;
}

@Table({ tableName: 'notifications', updatedAt: false })
export class Notification extends Model<
  InferAttributes<Notification>,
  InferCreationAttributes<Notification>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) type!: string;
  @Default({}) @Column(DataType.JSONB) data!: CreationOptional<Record<string, unknown>>;
  @Column(DataType.DATE) readAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
}

@Table({ tableName: 'notification_settings', timestamps: false })
export class NotificationSetting extends Model<
  InferAttributes<NotificationSetting>,
  InferCreationAttributes<NotificationSetting>
> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @PrimaryKey @Column(DataType.TEXT) type!: string;
  @Default(true) @Column(DataType.BOOLEAN) pushEnabled!: CreationOptional<boolean>;
}
