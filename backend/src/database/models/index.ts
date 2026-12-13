import type { ModelCtor } from 'sequelize-typescript';

import { AdminAuditLog, AdminUser, OtpCode, Session, User } from './identity.models';
import {
  Interest,
  Location,
  Photo,
  Preference,
  Profile,
  ProfileSensitive,
  UserInterest,
  Verification,
} from './profile.models';
import {
  Block,
  ConnectionRequest,
  Conversation,
  ConversationMember,
  DailyPick,
  Device,
  Message,
  Notification,
  NotificationSetting,
  Pass,
  Referral,
  Report,
  ShareLink,
} from './social.models';
import {
  AppSetting,
  BankAccount,
  Boost,
  CoinListing,
  CoinTransaction,
  Payment,
  Payout,
  Product,
  Subscription,
  Wallet,
  WebhookEvent,
} from './wallet.models';

export * from './identity.models';
export * from './profile.models';
export * from './social.models';
export * from './wallet.models';

export const ALL_MODELS: ModelCtor[] = [
  User,
  Session,
  OtpCode,
  AdminUser,
  AdminAuditLog,
  Profile,
  ProfileSensitive,
  Interest,
  UserInterest,
  Preference,
  Photo,
  Verification,
  Location,
  DailyPick,
  Pass,
  ConnectionRequest,
  Conversation,
  ConversationMember,
  Message,
  Block,
  Report,
  Referral,
  ShareLink,
  Device,
  Notification,
  NotificationSetting,
  Wallet,
  CoinTransaction,
  Product,
  AppSetting,
  WebhookEvent,
  Payment,
  Subscription,
  Boost,
  CoinListing,
  BankAccount,
  Payout,
];
