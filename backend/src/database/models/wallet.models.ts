import type { CreationOptional, InferAttributes, InferCreationAttributes } from 'sequelize';
import { Column, DataType, Default, ForeignKey, Model, PrimaryKey, Table } from 'sequelize-typescript';

import { AdminUser, User } from './identity.models';

// ───────────────────────────── wallet & ledger ─────────────────────────────

export const COIN_BUCKETS = ['locked', 'sellable', 'held'] as const;
export type CoinBucket = (typeof COIN_BUCKETS)[number];

export const COIN_REASONS = [
  'store_pack',
  'plan_grant',
  'web_pack',
  'invite_reward',
  'starter',
  'connect',
  'message',
  'boost',
  'connect_refund',
  'market_hold',
  'market_release',
  'market_sale',
  'market_purchase',
  'admin_adjust',
  'refund_revoke',
] as const;
export type CoinReason = (typeof COIN_REASONS)[number];

/** Running balances. Only ever changed in the same transaction as a `coin_transactions` row. */
@Table({ tableName: 'wallets', createdAt: false })
export class Wallet extends Model<InferAttributes<Wallet>, InferCreationAttributes<Wallet>> {
  @PrimaryKey @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Default(0) @Column(DataType.INTEGER) lockedBalance!: CreationOptional<number>;
  @Default(0) @Column(DataType.INTEGER) sellableBalance!: CreationOptional<number>;
  @Default(0) @Column(DataType.INTEGER) heldBalance!: CreationOptional<number>;
  /** BIGINT comes back from pg as a string; values stay well inside Number.MAX_SAFE_INTEGER. */
  @Default(0) @Column(DataType.BIGINT) earningsKobo!: CreationOptional<string>;
  @Default(0) @Column(DataType.INTEGER) override version!: CreationOptional<number>;
  declare updatedAt: CreationOptional<Date>;
}

/** Append-only ledger (a database trigger rejects UPDATE and DELETE). */
@Table({ tableName: 'coin_transactions', updatedAt: false })
export class CoinTransaction extends Model<
  InferAttributes<CoinTransaction>,
  InferCreationAttributes<CoinTransaction>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.INTEGER) amount!: number;
  @Column(DataType.TEXT) bucket!: CoinBucket;
  @Column(DataType.TEXT) reason!: CoinReason;
  @Column(DataType.TEXT) reference!: string | null;
  @Column(DataType.TEXT) idempotencyKey!: string;
  /** Balance of `bucket` after this row was applied. */
  @Column(DataType.INTEGER) balanceAfter!: number;
  declare createdAt: CreationOptional<Date>;
}

// ───────────────────────────── catalogue & settings ─────────────────────────────

export type ProductKind = 'coin_pack' | 'plan';

@Table({ tableName: 'products' })
export class Product extends Model<InferAttributes<Product>, InferCreationAttributes<Product>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @Column(DataType.TEXT) sku!: string;
  @Column(DataType.TEXT) kind!: ProductKind;
  @Column(DataType.TEXT) name!: string;
  /** Coins per pack, or per month for plans. */
  @Column(DataType.INTEGER) coins!: number;
  @Column(DataType.SMALLINT) periodMonths!: CreationOptional<number | null>;
  @Column(DataType.TEXT) appleProductId!: CreationOptional<string | null>;
  @Column(DataType.TEXT) googleProductId!: CreationOptional<string | null>;
  @Column(DataType.INTEGER) webPriceKobo!: CreationOptional<number | null>;
  @Default(true) @Column(DataType.BOOLEAN) active!: CreationOptional<boolean>;
  @Default(0) @Column(DataType.INTEGER) sortOrder!: CreationOptional<number>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

@Table({ tableName: 'app_settings', createdAt: false })
export class AppSetting extends Model<InferAttributes<AppSetting>, InferCreationAttributes<AppSetting>> {
  @PrimaryKey @Column(DataType.TEXT) key!: string;
  @Column(DataType.JSONB) value!: unknown;
  @Column(DataType.TEXT) description!: CreationOptional<string | null>;
  @ForeignKey(() => AdminUser) @Column(DataType.UUID) updatedBy!: CreationOptional<string | null>;
  declare updatedAt: CreationOptional<Date>;
}

// ───────────────────────────── payments ─────────────────────────────

export type PaymentProvider = 'revenuecat' | 'paystack';

/** Raw body of every webhook, stored before processing for audit and replay. */
@Table({ tableName: 'webhook_events', updatedAt: false })
export class WebhookEvent extends Model<
  InferAttributes<WebhookEvent>,
  InferCreationAttributes<WebhookEvent>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @Column(DataType.TEXT) provider!: PaymentProvider;
  @Column(DataType.TEXT) eventId!: string | null;
  @Column(DataType.TEXT) eventType!: string | null;
  @Column(DataType.BOOLEAN) signatureValid!: boolean;
  @Column(DataType.JSONB) payload!: unknown;
  @Column(DataType.DATE) processedAt!: CreationOptional<Date | null>;
  @Column(DataType.TEXT) error!: CreationOptional<string | null>;
  declare createdAt: CreationOptional<Date>;
}

@Table({ tableName: 'payments' })
export class Payment extends Model<InferAttributes<Payment>, InferCreationAttributes<Payment>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) provider!: PaymentProvider;
  @Column(DataType.TEXT) reference!: string;
  @ForeignKey(() => Product) @Column(DataType.UUID) productId!: string | null;
  @Column(DataType.TEXT) kind!: 'coin_pack' | 'plan' | 'market_purchase';
  @Column(DataType.BIGINT) amountMinor!: CreationOptional<string | null>;
  @Column(DataType.CHAR(3)) currency!: CreationOptional<string | null>;
  @Column(DataType.TEXT) status!: 'pending' | 'succeeded' | 'failed' | 'refunded';
  @Default(0) @Column(DataType.INTEGER) coinsGranted!: CreationOptional<number>;
  @ForeignKey(() => WebhookEvent) @Column(DataType.UUID) webhookEventId!: CreationOptional<string | null>;
  @Column(DataType.JSONB) raw!: CreationOptional<unknown>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

@Table({ tableName: 'subscriptions' })
export class Subscription extends Model<
  InferAttributes<Subscription>,
  InferCreationAttributes<Subscription>
> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @ForeignKey(() => Product) @Column(DataType.UUID) productId!: string;
  @Default('revenuecat') @Column(DataType.TEXT) provider!: CreationOptional<string>;
  @Column(DataType.TEXT) originalTransactionId!: string;
  @Column(DataType.TEXT) store!: CreationOptional<string | null>;
  @Column(DataType.TEXT) status!: 'active' | 'cancelled' | 'expired' | 'billing_issue';
  @Column(DataType.DATE) currentPeriodEnd!: CreationOptional<Date | null>;
  @Column(DataType.TEXT) cancelReason!: CreationOptional<string | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

@Table({ tableName: 'boosts', updatedAt: false })
export class Boost extends Model<InferAttributes<Boost>, InferCreationAttributes<Boost>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.DATE) startsAt!: Date;
  @Column(DataType.DATE) endsAt!: Date;
  @Column(DataType.INTEGER) coinsSpent!: number;
  @Default(0) @Column(DataType.INTEGER) views!: CreationOptional<number>;
  declare createdAt: CreationOptional<Date>;
}

// ───────────────────────────── coin market (FEATURE_COIN_MARKET) ─────────────────────────────

@Table({ tableName: 'coin_listings' })
export class CoinListing extends Model<InferAttributes<CoinListing>, InferCreationAttributes<CoinListing>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) sellerId!: string;
  @Column(DataType.INTEGER) coins!: number;
  @Column(DataType.INTEGER) coinsRemaining!: number;
  @Column(DataType.INTEGER) pricePerCoinKobo!: number;
  @Default('active') @Column(DataType.TEXT) status!: CreationOptional<'active' | 'sold' | 'cancelled'>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}

@Table({ tableName: 'bank_accounts', updatedAt: false })
export class BankAccount extends Model<InferAttributes<BankAccount>, InferCreationAttributes<BankAccount>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @Column(DataType.TEXT) bankCode!: string;
  @Column(DataType.TEXT) bankName!: string;
  /** Full account number, AES-256-GCM encrypted. */
  @Column(DataType.BLOB) accountNumberEnc!: Buffer;
  @Column(DataType.CHAR(4)) accountLast4!: string;
  @Column(DataType.TEXT) accountName!: string;
  @Column(DataType.TEXT) recipientCode!: CreationOptional<string | null>;
  @Column(DataType.DATE) verifiedAt!: CreationOptional<Date | null>;
  @Column(DataType.DATE) override deletedAt!: CreationOptional<Date | null>;
  declare createdAt: CreationOptional<Date>;
}

export type PayoutStatus =
  'requested' | 'approved' | 'processing' | 'paid' | 'failed' | 'reversed' | 'rejected';

@Table({ tableName: 'payouts' })
export class Payout extends Model<InferAttributes<Payout>, InferCreationAttributes<Payout>> {
  @PrimaryKey @Default(DataType.UUIDV4) @Column(DataType.UUID) override id!: CreationOptional<string>;
  @ForeignKey(() => User) @Column(DataType.UUID) userId!: string;
  @ForeignKey(() => BankAccount) @Column(DataType.UUID) bankAccountId!: string;
  @Column(DataType.BIGINT) amountKobo!: string;
  @Default('requested') @Column(DataType.TEXT) status!: CreationOptional<PayoutStatus>;
  @Column(DataType.TEXT) reference!: string;
  @Column(DataType.TEXT) transferCode!: CreationOptional<string | null>;
  @Default(false) @Column(DataType.BOOLEAN) requiresApproval!: CreationOptional<boolean>;
  @ForeignKey(() => AdminUser) @Column(DataType.UUID) approvedBy!: CreationOptional<string | null>;
  @Column(DataType.TEXT) failureReason!: CreationOptional<string | null>;
  declare createdAt: CreationOptional<Date>;
  declare updatedAt: CreationOptional<Date>;
}
