import { z } from 'zod';

/**
 * Every admin-editable setting, with its schema and default. Values live in `app_settings`;
 * the default applies when a row is missing. Values marked [DECIDE] in the spec start here.
 */
export const SETTINGS = {
  'cost.connect': {
    schema: z.number().int().min(0),
    default: 10,
    description: 'Coins to send a connect request',
  },
  'cost.message': { schema: z.number().int().min(0), default: 1, description: 'Coins per chat message' },
  'cost.boost': { schema: z.number().int().min(0), default: 30, description: 'Coins for one boost' },
  'boost.duration_minutes': { schema: z.number().int().positive(), default: 30, description: 'Boost length' },
  'coins.starter': {
    schema: z.number().int().min(0),
    default: 20,
    description: 'Coins granted on verification',
  },
  'coins.spend_order': {
    schema: z.enum(['locked_first', 'sellable_first']),
    default: 'locked_first' as const,
    description: 'Which bucket is spent first',
  },
  'connect.expiry_days': {
    schema: z.number().int().positive(),
    default: 7,
    description: 'Days before a request expires',
  },
  'connect.refund_on_decline': {
    schema: z.boolean(),
    default: true,
    description: 'Refund the connect cost when a request is declined',
  },
  'invite.reward_coins': {
    schema: z.number().int().min(0),
    default: 20,
    description: 'Coins per verified invitee',
  },
  'invite.cap': {
    schema: z.number().int().min(0),
    default: 10,
    description: 'Max rewarded invitees per inviter',
  },
  'verification.liveness_min': {
    schema: z.number().min(0).max(100),
    default: 90,
    description: 'Min liveness score',
  },
  'verification.face_match_min': {
    schema: z.number().min(0).max(100),
    default: 90,
    description: 'Min face match',
  },
  'moderation.reject_confidence': {
    schema: z.number().min(0).max(100),
    default: 90,
    description: 'Confidence at which explicit or violent content is rejected automatically',
  },
  'moderation.review_confidence': {
    schema: z.number().min(0).max(100),
    default: 60,
    description: 'Confidence at which a photo goes to the human review queue',
  },
  'photos.min_live': {
    schema: z.number().int().min(1),
    default: 3,
    description: 'Approved photos a live profile needs',
  },
  'photos.max': { schema: z.number().int().min(1).max(12), default: 6, description: 'Max profile photos' },
  'photos.uploads_per_hour': {
    schema: z.number().int().positive(),
    default: 20,
    description: 'Upload signatures a user may request per hour',
  },
  'discovery.weights': {
    schema: z.object({ interests: z.number(), activity: z.number(), completeness: z.number() }),
    default: { interests: 0.5, activity: 0.3, completeness: 0.2 },
    description: 'Ranking weights',
  },
  'discovery.daily_picks': { schema: z.number().int().positive(), default: 10, description: 'Picks per day' },
  'chat.rate_per_minute': {
    schema: z.number().int().positive(),
    default: 30,
    description: 'Messages per minute',
  },
  'chat.rate_per_minute_new': {
    schema: z.number().int().positive(),
    default: 10,
    description: 'Messages per minute for accounts under 7 days old',
  },
  'market.fee_bps': {
    schema: z.number().int().min(0).max(10_000),
    default: 1500,
    description: 'Platform fee (bps)',
  },
  'market.listing_min_coins': {
    schema: z.number().int().positive(),
    default: 50,
    description: 'Min listing size',
  },
  'market.listing_max_coins': {
    schema: z.number().int().positive(),
    default: 5000,
    description: 'Max listing size',
  },
  'market.price_min_kobo': {
    schema: z.number().int().positive(),
    default: 1000,
    description: 'Min price per coin',
  },
  'market.price_max_kobo': {
    schema: z.number().int().positive(),
    default: 10_000,
    description: 'Max price per coin',
  },
} as const;

export type SettingKey = keyof typeof SETTINGS;
export type SettingValue<K extends SettingKey> = z.infer<(typeof SETTINGS)[K]['schema']>;
