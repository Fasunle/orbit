import { z } from 'zod';

import { DEFAULT_TIME_ZONE, normalizeTimeZone } from '../common/time/time-zone';

const flag = (fallback: boolean) =>
  z
    .enum(['true', 'false', '1', '0'])
    .default(fallback ? 'true' : 'false')
    .transform((v) => v === 'true' || v === '1');

const bool = flag(false);

const csv = z
  .string()
  .default('')
  .transform((v) =>
    v
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean),
  );

/** 32-byte key encoded as base64 (generate with `openssl rand -base64 32`). */
const key32 = z
  .string()
  .refine((v) => Buffer.from(v, 'base64').length === 32, 'must be 32 bytes, base64 encoded');

const provider = <T extends [string, ...string[]]>(values: T) => z.enum(values).default(values[0]);

/** Placeholder used by the fake media provider; refused when talking to real Cloudinary. */
export const DEV_CLOUDINARY_SECRET = 'orbit-dev-cloudinary-secret';

export const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().default(3000),
  LOG_LEVEL: z.enum(['silent', 'fatal', 'error', 'warn', 'info', 'debug', 'trace']).default('info'),
  PUBLIC_BASE_URL: z.url().default('http://localhost:3000'),
  CORS_ORIGINS: csv,
  TRUST_PROXY: bool,
  SENTRY_DSN: z.string().optional(),
  /** Serve Swagger UI at /docs and the spec at /docs/openapi.json. */
  DOCS_ENABLED: flag(true),
  /** IANA zone used when a request or user has none (calendar logic only; storage is UTC). */
  DEFAULT_TIME_ZONE: z
    .string()
    .default(DEFAULT_TIME_ZONE)
    .transform((v, ctx) => {
      const zone = normalizeTimeZone(v);
      if (!zone) ctx.addIssue({ code: 'custom', message: 'must be an IANA time zone, e.g. Africa/Lagos' });
      return zone ?? v;
    }),

  DATABASE_URL: z.string().min(1),
  DATABASE_POOL_MAX: z.coerce.number().int().positive().default(10),
  DATABASE_SSL: bool,
  DATABASE_LOG_SQL: bool,
  REDIS_URL: z.string().min(1),

  JWT_ACCESS_SECRET: z.string().min(32),
  JWT_ACCESS_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(15 * 60),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(30),
  SIGNUP_TOKEN_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(15 * 60),
  /** HMAC pepper for OTP codes, blind indexes and other keyed hashes. */
  HASH_PEPPER: z.string().min(32),
  /** AES-256-GCM key for application-level column encryption. */
  DATA_ENCRYPTION_KEY: key32,

  OTP_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(5 * 60),
  OTP_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  OTP_MAX_PER_PHONE_WINDOW: z.coerce.number().int().positive().default(3),
  OTP_MAX_PER_IP_WINDOW: z.coerce.number().int().positive().default(20),
  OTP_WINDOW_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(15 * 60),
  /** Fake SMS only: fixed code to make local testing easy. */
  OTP_FAKE_CODE: z
    .string()
    .regex(/^\d{6}$/)
    .optional(),

  CURRENT_TERMS_VERSION: z.string().default('2026-01'),
  CURRENT_PRIVACY_VERSION: z.string().default('2026-01'),

  SMS_PROVIDER: provider(['fake', 'termii']),
  TERMII_API_KEY: z.string().optional(),
  TERMII_SENDER_ID: z.string().optional(),
  TERMII_BASE_URL: z.url().default('https://api.ng.termii.com'),

  SOCIAL_AUTH_PROVIDER: provider(['fake', 'real']),
  GOOGLE_CLIENT_IDS: csv,
  APPLE_CLIENT_IDS: csv,

  /**
   * Media is uploaded by the client straight to Cloudinary with a server-issued signature.
   * `fake` uses the same signing code with dev credentials but never calls Cloudinary.
   */
  MEDIA_PROVIDER: provider(['fake', 'cloudinary']),
  CLOUDINARY_CLOUD_NAME: z.string().default('orbit-dev'),
  CLOUDINARY_API_KEY: z.string().default('000000000000000'),
  CLOUDINARY_API_SECRET: z.string().default(DEV_CLOUDINARY_SECRET),
  /** Optional signed upload preset (size limits, incoming transformations) configured in Cloudinary. */
  CLOUDINARY_UPLOAD_PRESET: z.string().optional(),
  /** Root folder; assets go to `<folder>/<env>/users/<userId>/<kind>/<photoId>`. */
  CLOUDINARY_FOLDER: z.string().default('orbit'),
  /** Must match the account's API signature algorithm (Settings → Security). */
  CLOUDINARY_SIGNATURE_ALGORITHM: z.enum(['sha1', 'sha256']).default('sha1'),
  /** Seconds a signed upload stays usable before the client must ask again. */
  MEDIA_UPLOAD_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .max(3600)
    .default(30 * 60),
  MEDIA_MAX_UPLOAD_BYTES: z.coerce
    .number()
    .int()
    .positive()
    .default(10 * 1024 * 1024),

  /** Run background jobs in this process (set false on API-only instances). */
  QUEUE_WORKERS_ENABLED: flag(true),

  FACE_PROVIDER: provider(['fake', 'rekognition']),
  PUSH_PROVIDER: provider(['fake', 'fcm']),
  PAYSTACK_PROVIDER: provider(['fake', 'paystack']),
  PAYSTACK_SECRET_KEY: z.string().optional(),
  REVENUECAT_WEBHOOK_SECRET: z.string().optional(),
  GEOIP_PROVIDER: provider(['fake', 'maxmind']),
  GEOIP_DB_PATH: z.string().optional(),
  GEOCODER_PROVIDER: provider(['fake']),

  FEATURE_COIN_MARKET: bool,
});

export type Env = z.infer<typeof envSchema>;

export function parseEnv(raw: Record<string, unknown>): Env {
  const result = envSchema.safeParse(raw);
  if (!result.success) {
    const issues = result.error.issues.map((i) => `  - ${i.path.join('.')}: ${i.message}`).join('\n');
    throw new Error(`Invalid environment configuration:\n${issues}`);
  }
  const env = result.data;
  if (env.SMS_PROVIDER === 'termii' && !env.TERMII_API_KEY) throw new Error('TERMII_API_KEY is required');
  if (env.NODE_ENV === 'production' && env.OTP_FAKE_CODE) {
    throw new Error('OTP_FAKE_CODE is not allowed in production');
  }
  // The fake provider logs each SMS, OTP included; that must never reach production logs.
  if (env.NODE_ENV === 'production' && env.SMS_PROVIDER === 'fake') {
    throw new Error('SMS_PROVIDER=fake is not allowed in production');
  }
  if (env.MEDIA_PROVIDER === 'cloudinary' && env.CLOUDINARY_API_SECRET === DEV_CLOUDINARY_SECRET) {
    throw new Error('CLOUDINARY_API_SECRET must be set when MEDIA_PROVIDER=cloudinary');
  }
  return env;
}
