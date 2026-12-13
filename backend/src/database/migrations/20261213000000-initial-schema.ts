import type { MigrationFn } from '../umzug';

/**
 * Initial schema for the whole MVP data model (spec section 4).
 *
 * Conventions:
 * - uuid primary keys (gen_random_uuid), snake_case, timestamptz everywhere.
 * - Status-like columns are text + CHECK instead of Postgres enums so values can be
 *   added in a later migration without ALTER TYPE.
 * - Money in kobo, coins as integers.
 */
export const up: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(SQL_UP, { transaction });
};

export const down: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(SQL_DOWN, { transaction });
};

const SQL_UP = /* sql */ `
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS citext;

CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION forbid_mutation() RETURNS trigger AS $$
BEGIN RAISE EXCEPTION '% is append-only', TG_TABLE_NAME; END;
$$ LANGUAGE plpgsql;

-- ───────────────────────────── identity ─────────────────────────────

CREATE TABLE users (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone                text UNIQUE,
  phone_verified_at    timestamptz,
  email                citext,
  google_sub           text UNIQUE,
  apple_sub            text UNIQUE,
  status               text NOT NULL DEFAULT 'pending'
                       CHECK (status IN ('pending','active','suspended','banned','deleted')),
  date_of_birth        date NOT NULL,
  terms_version        text NOT NULL,
  terms_accepted_at    timestamptz NOT NULL,
  privacy_version      text NOT NULL,
  privacy_accepted_at  timestamptz NOT NULL,
  referral_code        text NOT NULL UNIQUE,
  verified_at          timestamptz,
  last_active_at       timestamptz,
  hidden_at            timestamptz,
  deleted_at           timestamptz,
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now(),
  CHECK (phone IS NOT NULL OR google_sub IS NOT NULL OR apple_sub IS NOT NULL)
);
CREATE INDEX users_status_idx ON users (status) WHERE deleted_at IS NULL;
CREATE INDEX users_deleted_at_idx ON users (deleted_at) WHERE deleted_at IS NOT NULL;

CREATE TABLE sessions (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  family_id           uuid NOT NULL,
  device_id           text NOT NULL,
  refresh_token_hash  text NOT NULL UNIQUE,
  user_agent          text,
  ip                  inet,
  expires_at          timestamptz NOT NULL,
  rotated_at          timestamptz,
  revoked_at          timestamptz,
  revoked_reason      text,
  created_at          timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX sessions_user_device_idx ON sessions (user_id, device_id) WHERE revoked_at IS NULL;
CREATE INDEX sessions_family_idx ON sessions (family_id);

CREATE TABLE otp_codes (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone        text NOT NULL,
  code_hash    text NOT NULL,
  attempts     smallint NOT NULL DEFAULT 0,
  expires_at   timestamptz NOT NULL,
  consumed_at  timestamptz,
  ip           inet,
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX otp_codes_phone_idx ON otp_codes (phone, created_at DESC);

CREATE TABLE admin_users (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email          citext NOT NULL UNIQUE,
  password_hash  text NOT NULL,
  role           text NOT NULL CHECK (role IN ('admin','moderator')),
  active         boolean NOT NULL DEFAULT true,
  last_login_at  timestamptz,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE admin_audit_log (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_user_id  uuid NOT NULL REFERENCES admin_users(id),
  action         text NOT NULL,
  target_type    text NOT NULL,
  target_id      text,
  data           jsonb NOT NULL DEFAULT '{}',
  ip             inet,
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX admin_audit_log_target_idx ON admin_audit_log (target_type, target_id, created_at DESC);
CREATE TRIGGER admin_audit_log_append_only BEFORE UPDATE OR DELETE ON admin_audit_log
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

-- ───────────────────────────── profile ─────────────────────────────

CREATE TABLE profiles (
  user_id       uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  first_name    text,
  sex           text CHECK (sex IN ('male','female')),
  seeking       text[] NOT NULL DEFAULT '{}',
  intent        text CHECK (intent IN ('dating','friendship','both')),
  bio           varchar(300),
  city          text,
  completeness  smallint NOT NULL DEFAULT 0 CHECK (completeness BETWEEN 0 AND 100),
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE profile_sensitive (
  user_id            uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  religion_enc       bytea,
  religion_bidx      text,
  show_religion      boolean NOT NULL DEFAULT false,
  nationality_enc    bytea,
  nationality_bidx   text,
  show_nationality   boolean NOT NULL DEFAULT false,
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX profile_sensitive_religion_idx ON profile_sensitive (religion_bidx) WHERE show_religion;
CREATE INDEX profile_sensitive_nationality_idx ON profile_sensitive (nationality_bidx) WHERE show_nationality;

CREATE TABLE interests (
  id          serial PRIMARY KEY,
  slug        text NOT NULL UNIQUE,
  name        text NOT NULL,
  category    text NOT NULL,
  emoji       text,
  sort_order  integer NOT NULL DEFAULT 0,
  active      boolean NOT NULL DEFAULT true
);

CREATE TABLE user_interests (
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  interest_id  integer NOT NULL REFERENCES interests(id),
  PRIMARY KEY (user_id, interest_id)
);
CREATE INDEX user_interests_interest_idx ON user_interests (interest_id);

CREATE TABLE preferences (
  user_id          uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  age_min          smallint NOT NULL DEFAULT 18 CHECK (age_min BETWEEN 18 AND 99),
  age_max          smallint NOT NULL DEFAULT 99 CHECK (age_max BETWEEN 18 AND 99),
  max_distance_km  integer NOT NULL DEFAULT 50 CHECK (max_distance_km BETWEEN 1 AND 500),
  sexes            text[] NOT NULL DEFAULT '{}',
  nationalities    text[] NOT NULL DEFAULT '{}',
  religions        text[] NOT NULL DEFAULT '{}',
  updated_at       timestamptz NOT NULL DEFAULT now(),
  CHECK (age_min <= age_max)
);

CREATE TABLE photos (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind               text NOT NULL DEFAULT 'profile' CHECK (kind IN ('profile','message','selfie')),
  status             text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected','in_review')),
  position           smallint,
  original_key       text NOT NULL,
  resized_key        text,
  thumb_key          text,
  mime_type          text NOT NULL,
  size_bytes         integer,
  uploaded_at        timestamptz,
  has_face           boolean,
  moderation_labels  jsonb,
  rejection_reason   text,
  reviewed_by        uuid REFERENCES admin_users(id),
  deleted_at         timestamptz,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX photos_user_idx ON photos (user_id, position) WHERE deleted_at IS NULL;
CREATE INDEX photos_review_idx ON photos (created_at) WHERE status = 'in_review';
CREATE UNIQUE INDEX photos_user_position_uidx ON photos (user_id, position)
  WHERE kind = 'profile' AND deleted_at IS NULL AND position IS NOT NULL;

CREATE TABLE verifications (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type          text NOT NULL CHECK (type IN ('selfie','location')),
  result        text NOT NULL CHECK (result IN ('pending','passed','failed','review')),
  scores        jsonb NOT NULL DEFAULT '{}',
  provider_ref  text,
  reason        text,
  reviewed_by   uuid REFERENCES admin_users(id),
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX verifications_user_type_idx ON verifications (user_id, type, created_at DESC);
CREATE INDEX verifications_review_idx ON verifications (created_at) WHERE result = 'review';

CREATE TABLE locations (
  user_id      uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  point        geography(Point, 4326) NOT NULL,
  accuracy_m   integer,
  country      char(2),
  ip_country   char(2),
  city         text,
  verified_at  timestamptz,
  updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX locations_point_gist ON locations USING gist (point);

-- ───────────────────────────── discovery ─────────────────────────────

CREATE TABLE daily_picks (
  user_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pick_date        date NOT NULL,
  picked_user_ids  uuid[] NOT NULL,
  created_at       timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, pick_date)
);

CREATE TABLE passes (
  user_id         uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  passed_user_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  expires_at      timestamptz NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, passed_user_id)
);

CREATE TABLE boosts (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  starts_at    timestamptz NOT NULL,
  ends_at      timestamptz NOT NULL,
  coins_spent  integer NOT NULL,
  views        integer NOT NULL DEFAULT 0,
  created_at   timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_at > starts_at)
);
CREATE INDEX boosts_user_idx ON boosts (user_id, ends_at DESC);
CREATE INDEX boosts_active_idx ON boosts (ends_at);

-- ───────────────────────────── connections & chat ─────────────────────────────

CREATE TABLE connection_requests (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_user_id   uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  to_user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status         text NOT NULL DEFAULT 'pending'
                 CHECK (status IN ('pending','accepted','declined','expired','cancelled','unmatched')),
  coins_spent    integer NOT NULL DEFAULT 0,
  expires_at     timestamptz NOT NULL,
  responded_at   timestamptz,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CHECK (from_user_id <> to_user_id)
);
CREATE INDEX connection_requests_to_status_idx ON connection_requests (to_user_id, status);
CREATE INDEX connection_requests_from_status_idx ON connection_requests (from_user_id, status);
-- At most one live (pending or accepted) connection per pair, in either direction.
CREATE UNIQUE INDEX connection_requests_live_pair_uidx
  ON connection_requests (LEAST(from_user_id, to_user_id), GREATEST(from_user_id, to_user_id))
  WHERE status IN ('pending','accepted');

CREATE TABLE conversations (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  connection_request_id  uuid NOT NULL UNIQUE REFERENCES connection_requests(id),
  status                 text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed')),
  closed_reason          text CHECK (closed_reason IN ('unmatched','blocked','deleted','admin')),
  closed_at              timestamptz,
  last_message_at        timestamptz,
  created_at             timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE conversation_members (
  conversation_id  uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  user_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  last_read_at     timestamptz,
  messages_sent    integer NOT NULL DEFAULT 0,
  PRIMARY KEY (conversation_id, user_id)
);
CREATE INDEX conversation_members_user_idx ON conversation_members (user_id);

CREATE TABLE messages (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id  uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id        uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  client_id        text NOT NULL,
  kind             text NOT NULL DEFAULT 'text' CHECK (kind IN ('text','photo')),
  body             text,
  photo_id         uuid REFERENCES photos(id),
  coins_spent      integer NOT NULL DEFAULT 0,
  flagged          boolean NOT NULL DEFAULT false,
  flag_reasons     text[] NOT NULL DEFAULT '{}',
  deleted_at       timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (sender_id, client_id),
  CHECK (body IS NOT NULL OR photo_id IS NOT NULL)
);
CREATE INDEX messages_conversation_created_idx ON messages (conversation_id, created_at DESC, id DESC);
CREATE INDEX messages_flagged_idx ON messages (created_at) WHERE flagged;

-- ───────────────────────────── safety ─────────────────────────────

CREATE TABLE blocks (
  blocker_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  blocked_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id),
  CHECK (blocker_id <> blocked_id)
);
CREATE INDEX blocks_blocked_idx ON blocks (blocked_id);

CREATE TABLE reports (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reported_user_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reason            text NOT NULL,
  severity          text NOT NULL CHECK (severity IN ('low','medium','high')),
  details           text,
  message_ids       uuid[] NOT NULL DEFAULT '{}',
  status            text NOT NULL DEFAULT 'open' CHECK (status IN ('open','reviewing','actioned','dismissed')),
  reviewed_by       uuid REFERENCES admin_users(id),
  reviewed_at       timestamptz,
  created_at        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX reports_queue_idx ON reports (severity DESC, created_at) WHERE status IN ('open','reviewing');
CREATE INDEX reports_reported_idx ON reports (reported_user_id);

-- ───────────────────────────── coins & payments ─────────────────────────────

CREATE TABLE products (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sku                text NOT NULL UNIQUE,
  kind               text NOT NULL CHECK (kind IN ('coin_pack','plan')),
  name               text NOT NULL,
  coins              integer NOT NULL CHECK (coins > 0),
  period_months      smallint CHECK (period_months > 0),
  apple_product_id   text UNIQUE,
  google_product_id  text UNIQUE,
  web_price_kobo     integer CHECK (web_price_kobo > 0),
  active             boolean NOT NULL DEFAULT true,
  sort_order         integer NOT NULL DEFAULT 0,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  CHECK ((kind = 'plan') = (period_months IS NOT NULL))
);

CREATE TABLE app_settings (
  key          text PRIMARY KEY,
  value        jsonb NOT NULL,
  description  text,
  updated_by   uuid REFERENCES admin_users(id),
  updated_at   timestamptz NOT NULL DEFAULT now()
);

-- Balances may go negative after a store refund; spending is blocked until topped up.
CREATE TABLE wallets (
  user_id           uuid PRIMARY KEY REFERENCES users(id) ON DELETE RESTRICT,
  locked_balance    integer NOT NULL DEFAULT 0,
  sellable_balance  integer NOT NULL DEFAULT 0,
  held_balance      integer NOT NULL DEFAULT 0 CHECK (held_balance >= 0),
  earnings_kobo     bigint NOT NULL DEFAULT 0 CHECK (earnings_kobo >= 0),
  version           integer NOT NULL DEFAULT 0,
  updated_at        timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE coin_transactions (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  amount           integer NOT NULL CHECK (amount <> 0),
  bucket           text NOT NULL CHECK (bucket IN ('locked','sellable','held')),
  reason           text NOT NULL CHECK (reason IN (
                     'store_pack','plan_grant','web_pack','invite_reward','starter','connect','message','boost',
                     'connect_refund','market_hold','market_release','market_sale','market_purchase',
                     'admin_adjust','refund_revoke')),
  reference        text,
  idempotency_key  text NOT NULL UNIQUE,
  balance_after    integer NOT NULL,
  created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX coin_transactions_user_idx ON coin_transactions (user_id, created_at DESC, id DESC);
CREATE INDEX coin_transactions_reference_idx ON coin_transactions (reference) WHERE reference IS NOT NULL;
CREATE TRIGGER coin_transactions_append_only BEFORE UPDATE OR DELETE ON coin_transactions
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

CREATE TABLE webhook_events (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  provider         text NOT NULL CHECK (provider IN ('revenuecat','paystack')),
  event_id         text,
  event_type       text,
  signature_valid  boolean NOT NULL,
  payload          jsonb NOT NULL,
  processed_at     timestamptz,
  error            text,
  created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX webhook_events_provider_event_uidx ON webhook_events (provider, event_id) WHERE event_id IS NOT NULL;

CREATE TABLE payments (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id           uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  provider          text NOT NULL CHECK (provider IN ('revenuecat','paystack')),
  reference         text NOT NULL,
  product_id        uuid REFERENCES products(id),
  kind              text NOT NULL CHECK (kind IN ('coin_pack','plan','market_purchase')),
  amount_minor      bigint,
  currency          char(3),
  status            text NOT NULL CHECK (status IN ('pending','succeeded','failed','refunded')),
  coins_granted     integer NOT NULL DEFAULT 0,
  webhook_event_id  uuid REFERENCES webhook_events(id),
  raw               jsonb,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, reference)
);
CREATE INDEX payments_user_idx ON payments (user_id, created_at DESC);

CREATE TABLE subscriptions (
  id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  product_id               uuid NOT NULL REFERENCES products(id),
  provider                 text NOT NULL DEFAULT 'revenuecat',
  original_transaction_id  text NOT NULL,
  store                    text,
  status                   text NOT NULL CHECK (status IN ('active','cancelled','expired','billing_issue')),
  current_period_end       timestamptz,
  cancel_reason            text,
  created_at               timestamptz NOT NULL DEFAULT now(),
  updated_at               timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, original_transaction_id)
);
CREATE INDEX subscriptions_user_idx ON subscriptions (user_id);

-- ───────────────────────────── growth ─────────────────────────────

CREATE TABLE referrals (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  inviter_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  invitee_id          uuid NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  source              text NOT NULL CHECK (source IN ('code','link','share_link')),
  status              text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','rewarded','rejected')),
  reject_reason       text,
  invitee_phone_hash  text,
  invitee_device_id   text,
  reward_coins        integer,
  rewarded_at         timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now(),
  CHECK (inviter_id <> invitee_id)
);
CREATE INDEX referrals_inviter_idx ON referrals (inviter_id, status);
-- Once per phone and once per device across the whole platform.
CREATE UNIQUE INDEX referrals_rewarded_phone_uidx ON referrals (invitee_phone_hash) WHERE status = 'rewarded';
CREATE UNIQUE INDEX referrals_rewarded_device_uidx ON referrals (invitee_device_id) WHERE status = 'rewarded';

CREATE TABLE share_links (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id        uuid NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  slug           text NOT NULL UNIQUE,
  enabled        boolean NOT NULL DEFAULT true,
  views          integer NOT NULL DEFAULT 0,
  signups        integer NOT NULL DEFAULT 0,
  image_key      text,
  image_version  text,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);

-- ───────────────────────────── notifications ─────────────────────────────

CREATE TABLE devices (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_id     text NOT NULL,
  platform      text NOT NULL CHECK (platform IN ('ios','android','web')),
  fcm_token     text UNIQUE,
  app_version   text,
  last_seen_at  timestamptz NOT NULL DEFAULT now(),
  created_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, device_id)
);

CREATE TABLE notifications (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type        text NOT NULL,
  data        jsonb NOT NULL DEFAULT '{}',
  read_at     timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX notifications_user_idx ON notifications (user_id, created_at DESC);
CREATE INDEX notifications_unread_idx ON notifications (user_id) WHERE read_at IS NULL;

CREATE TABLE notification_settings (
  user_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type          text NOT NULL,
  push_enabled  boolean NOT NULL DEFAULT true,
  PRIMARY KEY (user_id, type)
);

-- ───────────────────────────── coin market (feature-flagged) ─────────────────────────────

CREATE TABLE coin_listings (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id            uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  coins                integer NOT NULL CHECK (coins > 0),
  coins_remaining      integer NOT NULL CHECK (coins_remaining >= 0),
  price_per_coin_kobo  integer NOT NULL CHECK (price_per_coin_kobo > 0),
  status               text NOT NULL DEFAULT 'active' CHECK (status IN ('active','sold','cancelled')),
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX coin_listings_active_idx ON coin_listings (price_per_coin_kobo, created_at) WHERE status = 'active';

CREATE TABLE bank_accounts (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  bank_code           text NOT NULL,
  bank_name           text NOT NULL,
  account_number_enc  bytea NOT NULL,
  account_last4       char(4) NOT NULL,
  account_name        text NOT NULL,
  recipient_code      text,
  verified_at         timestamptz,
  deleted_at          timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX bank_accounts_user_idx ON bank_accounts (user_id) WHERE deleted_at IS NULL;

CREATE TABLE payouts (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  bank_account_id    uuid NOT NULL REFERENCES bank_accounts(id),
  amount_kobo        bigint NOT NULL CHECK (amount_kobo > 0),
  status             text NOT NULL DEFAULT 'requested'
                     CHECK (status IN ('requested','approved','processing','paid','failed','reversed','rejected')),
  reference          text NOT NULL UNIQUE,
  transfer_code      text,
  requires_approval  boolean NOT NULL DEFAULT false,
  approved_by        uuid REFERENCES admin_users(id),
  failure_reason     text,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX payouts_user_idx ON payouts (user_id, created_at DESC);
CREATE INDEX payouts_queue_idx ON payouts (created_at) WHERE status IN ('requested','approved');

-- updated_at triggers
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['users','admin_users','profiles','profile_sensitive','preferences','photos','locations',
    'connection_requests','products','app_settings','wallets','payments','subscriptions','share_links',
    'coin_listings','payouts']
  LOOP
    EXECUTE format('CREATE TRIGGER %I_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t, t);
  END LOOP;
END $$;
`;

const SQL_DOWN = /* sql */ `
DROP TABLE IF EXISTS payouts, bank_accounts, coin_listings, notification_settings, notifications, devices,
  share_links, referrals, subscriptions, payments, webhook_events, coin_transactions, wallets, app_settings,
  products, reports, blocks, messages, conversation_members, conversations, connection_requests, boosts, passes,
  daily_picks, locations, verifications, photos, preferences, user_interests, interests, profile_sensitive,
  profiles, admin_audit_log, admin_users, otp_codes, sessions, users CASCADE;
DROP FUNCTION IF EXISTS set_updated_at();
DROP FUNCTION IF EXISTS forbid_mutation();
`;
