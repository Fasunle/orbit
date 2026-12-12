# ORBIT meetup app: backend spec for the MVP

This is the build spec for the backend of the meetup app MVP (working name ORBIT). The Flutter app is built from `design/README.md` in the app repo. Read this whole file before writing code, and build in the milestone order at the end.

Where this spec says **[DECIDE]**, the value is not settled yet. Put it in config or the `products` / `app_settings` tables, never hard-code it.

## 1. Goal

Verified adults find people nearby who share their interests, spend coins to connect, and chat in real time. The backend owns identity, verification, matching, coins, payments, chat, safety and admin. The app never decides anything about money, verification or visibility; the server does.

Out of scope for the MVP: video or voice calls, group chats, events and paid meetups, ID-document checks, ML matching.

## 2. Stack and conventions

- **Runtime:** Node.js 22 LTS, TypeScript strict mode, NestJS 11.
- **Database:** PostgreSQL 16 with PostGIS. ORM: Prisma; use `$queryRaw` with tagged templates for PostGIS queries. Every schema change is a migration.
- **Cache and jobs:** Redis 7; BullMQ for background jobs and delayed jobs.
- **Real time:** Socket.IO on a NestJS gateway, with the Redis adapter so it scales across instances.
- **Storage:** S3-compatible (DigitalOcean Spaces or Cloudflare R2), private bucket, signed upload and download URLs, CDN for approved photos.
- **External services:** Termii (SMS OTP), Google and Apple sign-in, AWS Rekognition (moderation, face compare, Face Liveness), Firebase Cloud Messaging, RevenueCat (store purchases), Paystack (web payments, bank account check, transfers), MaxMind GeoLite2 (IP country).
- **API:** REST under `/v1`, JSON, OpenAPI docs generated with `@nestjs/swagger` at `/docs` so the Flutter app can generate its client. Validation with class-validator on every DTO. Errors use one shape: `{ "error": { "code": "INSUFFICIENT_COINS", "message": "...", "details": {} } }`.
- **Money and coins:** integers only. Naira amounts are stored in kobo. Coins are whole numbers.
- **Time:** store UTC (`timestamptz`); the app formats for the user.
- **Logging and errors:** pino JSON logs without phone numbers, tokens or message bodies; Sentry for exceptions.
- **Local dev:** `docker-compose.yml` with postgis/postgis, redis and minio. A `.env.example` lists every variable. Seed script creates interests, products and about 30 demo users that match the names on the mockups (Ada, Tobi, Zara, Musa, Kemi and others) around Lagos.
- **Every external service sits behind an interface** in `src/integrations/` with a fake implementation used in tests and local dev, selected by env (`SMS_PROVIDER=fake|termii`, and so on).

Suggested modules: `auth`, `users`, `profiles`, `photos`, `verification`, `discovery`, `connections`, `chat`, `wallet`, `payments`, `boosts`, `referrals`, `market` (selling coins and payouts), `notifications`, `share-links`, `safety`, `account`, `admin`, `settings`.

## 3. Feature requirements

### 3.1 Auth and sessions

- Phone sign-in: `POST /v1/auth/otp/request` (phone in E.164; Nigerian numbers first), `POST /v1/auth/otp/verify`. 6-digit code, valid 5 minutes, at most 5 tries, at most 3 requests per phone per 15 minutes and per IP limits. Store only a hash of the code.
- Google and Apple sign-in: `POST /v1/auth/google`, `POST /v1/auth/apple`; verify the ID token server side. A phone number is still required before the profile can go live.
- Tokens: JWT access token (15 minutes) and a rotating refresh token (30 days) stored hashed per device in `sessions`. Reusing an old refresh token revokes that device's sessions. `POST /v1/auth/refresh`, `POST /v1/auth/logout`.
- Sign-up records acceptance of terms and privacy policy (version and time) and the date of birth. Under-18 date of birth is refused and the account is not created.
- User status: `pending` (signed up, not live), `active`, `suspended`, `banned`, `deleted`.

### 3.2 Profile, interests and preferences

- `GET/PATCH /v1/me/profile`: first name, date of birth (not editable after set, except by admin), sex, seeking (sexes), intent (dating, friendship, both), bio (max 300 characters), city (derived from location).
- Sensitive fields in `profile_sensitive`: religion, nationality, each with its own `show_*` switch, default off. Encrypt these columns at the application level (AES-256-GCM, key from env or a KMS). They are returned to other users only when the owner has turned the switch on.
- Interests: `GET /v1/interests` (catalogue), `PUT /v1/me/interests` (3 to 10).
- Preferences: `GET/PUT /v1/me/preferences`: age range (18 to 99), max distance (km), sexes, nationalities, religions. A filter on religion or nationality only matches people who chose to show that field.
- Age is always computed from date of birth.

### 3.3 Photos

- `POST /v1/me/photos/upload-url` returns a signed PUT URL and a pending photo id (JPEG, PNG or HEIC, max 10 MB). `POST /v1/me/photos/{id}/confirm` queues moderation.
- Moderation job: Rekognition `DetectModerationLabels` (reject explicit nudity and graphic violence; send borderline confidence to the human queue) and `DetectFaces` (at least one face, otherwise "needs review"). Store a resized copy and a thumbnail.
- Status per photo: `pending`, `approved`, `rejected`, `in_review`. Push a notification when a photo is approved or rejected.
- 3 to 6 photos. `PUT /v1/me/photos/order` reorders; position 0 is the main photo. Deleting is blocked if it would leave fewer than 3 approved photos on a live profile.

### 3.4 Verification

- **Selfie liveness:** `POST /v1/me/verification/selfie/session` creates a Rekognition Face Liveness session; `POST /v1/me/verification/selfie/complete` reads the result. Pass needs liveness confidence of at least 90 **[DECIDE threshold]** and a `CompareFaces` match of at least 90 against at least 2 approved profile photos. Keep the reference image private; delete it after 30 days.
- **Location check:** `POST /v1/me/location` with latitude, longitude, accuracy and the app's mock-location flag. Fail if the mock flag is set, accuracy is worse than 500 m, or the IP country (GeoLite2) differs from the GPS country (allow a manual review path for VPN users). Store the point rounded to about 1 km (round to 2 decimal places) as a PostGIS `geography(Point)`; derive city by reverse geocoding the rounded point. Re-check when the app reports a new location more than 50 km away.
- Every check writes a row in `verifications` (type, result, scores, provider reference, time).
- A profile becomes `active` and visible in discovery only when it has at least 3 approved photos, a passed selfie check and a passed location check. Then set `verified_at`, push "You're verified", and trigger the referral reward (3.10).

### 3.5 Discovery and matching

- `GET /v1/discover/picks`: up to 10 curated picks per day, stored per user per day so they don't change on refresh.
- `GET /v1/discover`: filterable grid with cursor pagination. Query params override saved preferences for that request.
- Hard filters first: both users `active`; each matches the other's sex and seeking; age in range both ways; within max distance (`ST_DWithin`); not blocked either way; no open or accepted connection between them; not the user themselves; sensitive-field filters only against people who show that field.
- Score the rest: shared interests (weight 0.5), recent activity (0.3), profile completeness (0.2) **[DECIDE weights]**. Boosted profiles (3.9) come first.
- `GET /v1/discover/nearby`: people within 5 km who were active in the last 15 minutes, with distance rounded up to the next whole km ("about 2 km"). Never return coordinates of other users.
- Each profile card returns: id, first name, age, city, rounded distance, approved photo URLs, bio, interests, verified flag, online flag, and sensitive fields only if shown.
- `POST /v1/discover/{userId}/pass` hides a profile for 30 days. Browsing and passing are free.

### 3.6 Connections

- `POST /v1/connections` `{ toUserId }`: spends the Connect cost (10 coins **[DECIDE]**) in the same transaction that creates a `pending` request. Returns `402 INSUFFICIENT_COINS` with `{ required, balance }` so the app can show the out-of-coins sheet.
- `POST /v1/connections/{id}/accept` is free and creates a conversation; push "Connection accepted" to the sender. `POST /v1/connections/{id}/decline`.
- A request not accepted within 7 days expires and its coins go back to the sender (BullMQ delayed job, ledger reason `connect_refund`). A declined request is also refunded **[DECIDE: refund on decline or only on expiry]**.
- `GET /v1/connections?direction=incoming|outgoing&status=` lists requests; `GET /v1/connections/accepted` lists connections.
- `DELETE /v1/connections/{id}` unmatches: the conversation closes for both and neither can message again.

### 3.7 Chat

- Socket.IO namespace `/chat`, JWT in the handshake. Events: `message:send` (client to server, with a client-generated id for de-duplication), `message:new`, `message:ack`, `typing`, `message:read`, `presence`.
- REST fallback and history: `GET /v1/conversations` (with last message and unread count), `GET /v1/conversations/{id}/messages?before=` (cursor), `POST /v1/conversations/{id}/messages`, `POST /v1/conversations/{id}/read`.
- Each message sent costs 1 coin **[DECIDE]**, charged in the same transaction that stores it.
- Photo messages use a signed upload URL and the same moderation job as profile photos.
- Safety: for each new conversation, block links and phone numbers in the first 5 messages from each side; per-user rate limit (e.g. 30 messages a minute, lower for accounts under 7 days old); keyword list flags scam and harassment phrases to the moderation queue without blocking the message.
- When the receiver is offline, send a push through FCM with the sender's first name and "sent you a message" (no message text in the push by default).
- Presence (online, last active) lives in Redis.

### 3.8 Coins, wallet and products

- `products` holds every coin pack and plan (SKU, kind, coins, Apple and Google product ids, web price in kobo, active) and `app_settings` holds action costs (connect, message, boost), invite reward, invite cap, starter coins, market fee. All are editable from admin. Starting values to seed: packs of 100, 300 and 800 coins; monthly and 3-month plans that grant coins each month **[DECIDE amounts and prices]**.
- `coin_transactions` is the append-only ledger: user, amount (+/-), bucket, reason (`store_pack`, `plan_grant`, `web_pack`, `invite_reward`, `starter`, `connect`, `message`, `boost`, `connect_refund`, `market_hold`, `market_release`, `market_sale`, `market_purchase`, `admin_adjust`, `refund_revoke`), reference, idempotency key (unique), created_at.
- `wallets` keeps two running balances: `locked` (store-bought and plan coins, which can only be spent) and `sellable` (earned and web-bought coins, which can be spent or sold). Spending takes `locked` coins first **[DECIDE spend order]**. Balances are only ever changed in the same transaction as a ledger row.
- Spending runs in one transaction: `SELECT ... FOR UPDATE` on the wallet row, check balance, write the ledger row, update the balance. Two quick taps must not spend the same coins twice; an idempotency key from the app makes retries safe.
- `GET /v1/wallet` (balances), `GET /v1/wallet/transactions` (paged history), `GET /v1/products` (packs and plans for the user's platform).
- Coins never expire.

### 3.9 Boost

- `POST /v1/boosts` spends 30 coins **[DECIDE]** and boosts the profile for 30 minutes (one active boost at a time). Boosted users rank first in discovery and nearby for others whose filters they match.
- `GET /v1/boosts/current` returns time left. Record views gained during the boost for the app's "views" figure.

### 3.10 Invites and referrals

- Each user has a code and an invite link (`/i/{code}`). `GET /v1/me/referrals` returns the code, link, friends invited, rewards earned and the cap.
- The invitee enters the code at sign-up or arrives through the link (deferred deep link). The reward (20 coins **[DECIDE]**, `sellable` bucket) is paid only when the invitee becomes verified (3.4), once per invitee, once per phone number and device id, up to 10 rewarded friends per inviter **[DECIDE]**. A person who signs up from a shared profile link counts as that user's invite.
- Push "You earned 20 coins" to the inviter.

### 3.11 Payments

- **Store purchases (RevenueCat):** the app buys through the RevenueCat SDK with the user's id as the RevenueCat app user id. `POST /v1/webhooks/revenuecat` checks the authorization header secret, then handles `INITIAL_PURCHASE`, `RENEWAL`, `NON_RENEWING_PURCHASE` (coin packs), `PRODUCT_CHANGE`, `CANCELLATION`, `EXPIRATION`, `BILLING_ISSUE` and `REFUND_REVERSED`. Check RevenueCat's current webhook docs for the exact event list. A refund arrives as `CANCELLATION` with `cancel_reason` `CUSTOMER_SUPPORT`. Packs credit `locked` coins; plans credit their monthly coins on purchase and each renewal; a refund removes the coins it granted (the balance may go negative and blocks spending until topped up). Keep `subscriptions` in sync.
- **Web purchases (Paystack):** `POST /v1/payments/paystack/initialize` (signed-in web user, product SKU) creates a Paystack transaction and returns the checkout URL. `POST /v1/webhooks/paystack` checks the `x-paystack-signature` HMAC SHA-512 against the secret key, then calls Paystack's verify-transaction API and checks amount, currency and status before crediting `sellable` coins.
- `payments` has a unique index on (provider, reference) so a repeated webhook can never grant twice. Every webhook body is stored raw for audit.
- The app never sends "I paid"; coins appear only from verified webhooks. The app refreshes the wallet over the socket (`wallet:updated` event) or by polling.
- Inside the app, coins and plans are only sold through RevenueCat. Paystack is for the website only.

### 3.12 Selling coins and cash-out (behind a feature flag)

Keep all of this behind `FEATURE_COIN_MARKET=false` until a lawyer has confirmed the model and a licensed payout partner is chosen.

- Only `sellable` coins can be listed. `POST /v1/market/listings` `{ coins, pricePerCoinKobo }` moves the coins from `sellable` into a hold (`market_hold`). `DELETE` a listing releases them. Min and max listing size and price bounds come from `app_settings`.
- Buying a listing is a real-money purchase of in-app currency, so it happens on the website through Paystack only, never inside the mobile app. When the payment is verified, the coins move to the buyer's `sellable` bucket and the seller's naira earnings (price minus the platform fee **[DECIDE fee]**) are credited to an earnings balance in `payouts`.
- **Bank accounts:** `POST /v1/me/bank-accounts` resolves the account number with Paystack's resolve-account API, stores bank code, masked number and the account name, and requires the account name to match the user's verified name. Never store the full account number in plain text.
- **Identity check before the first payout:** through the chosen partner (BVN or NIN check) **[DECIDE partner]**.
- **Payouts:** `POST /v1/me/payouts` creates a payout request; daily and monthly limits **[DECIDE]**; first payout and any above a threshold need admin approval; then send with Paystack Transfers (transfer recipient, then transfer) and update status from the transfer webhooks (`transfer.success`, `transfer.failed`, `transfer.reversed`).

### 3.13 Notifications

- `POST /v1/me/devices` registers an FCM token per device; remove tokens that FCM reports as invalid.
- Store every in-app notification in `notifications` (type, data, read_at). `GET /v1/notifications`, `POST /v1/notifications/read`.
- Types: connection request, connection accepted, new message, photo approved or rejected, verified, coins added, invite reward, coin sale, payout sent, boost ended, account warning.
- `PATCH /v1/me/notification-settings` turns each type on or off for push.

### 3.14 Profile sharing

- `POST /v1/me/share-link` creates or returns the user's link (`https://<domain>/p/{slug}`); `PATCH` turns it on or off; record views and sign-ups.
- `GET /p/{slug}` (public, no auth) serves an HTML page with Open Graph and Twitter card tags and a share image. The page and image show only first name, age, city, main photo and up to 5 interests, never religion, nationality, distance or location. A turned-off or unknown link returns a generic page.
- Render the 1200 x 630 share image server side and cache it in storage; regenerate when the main photo or name changes.
- Serve `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` so links open the app on iOS and Android.

### 3.15 Safety and moderation

- `POST /v1/blocks`, `DELETE /v1/blocks/{userId}`, `GET /v1/blocks`. A block hides both people from each other everywhere and closes any conversation.
- `POST /v1/reports` (reason, optional details, optional message ids). Severity from reason; high severity (minor, threat, scam) goes to the top of the queue and auto-hides the reported profile after 3 reports from different verified users until reviewed.
- Rate limits in Redis on OTP, connect requests, messages, reports and uploads.

### 3.16 Account

- `POST /v1/me/export` queues a job that builds a JSON export of the user's data and emails or returns a signed download link.
- `DELETE /v1/me` soft-deletes: the profile is hidden at once, and the user can come back by logging in within 30 days. After 30 days a job deletes personal data, photos and messages they sent, and keeps only anonymised ledger and payment rows needed for accounting. Coins are lost. Plans bought in a store must be cancelled in that store (the app shows this).

### 3.17 Admin API

- Separate `/v1/admin` routes with roles `admin` and `moderator`, and an audit log of every admin action.
- Moderation queue (reports, flagged messages, photos in review), user search, warn, suspend, ban and unban, approve or reject photos, manual verification review, coin adjustments (with a reason), refunds, payout approvals, products and settings, basic counts (sign-ups, verified users, connects, revenue).
- The admin web app (Next.js) is a separate build; this spec only covers its API.

## 4. Data model

Tables: `users`, `sessions`, `otp_codes`, `profiles`, `profile_sensitive`, `photos`, `verifications`, `locations`, `interests`, `user_interests`, `preferences`, `daily_picks`, `passes`, `connection_requests`, `conversations`, `messages`, `blocks`, `reports`, `wallets`, `coin_transactions`, `products`, `app_settings`, `payments`, `subscriptions`, `boosts`, `referrals`, `coin_listings`, `bank_accounts`, `payouts`, `devices`, `notifications`, `notification_settings`, `share_links`, `admin_users`, `admin_audit_log`, `webhook_events`.

Notes:
- A conversation is created only when a connection request is accepted (this replaces the "mutual like" match in the first plan).
- Indexes: GiST on `locations.point`; unique (provider, reference) on `payments`; unique idempotency key on `coin_transactions`; (conversation_id, created_at) on `messages`; (to_user_id, status) on `connection_requests`.
- Soft-delete columns where the account flow needs them.

## 5. Quality bar

- Unit tests for the wallet, spending, refunds and webhooks (including duplicate and out-of-order webhooks). End-to-end tests with Testcontainers (Postgres with PostGIS, Redis) for sign-up to first chat.
- Concurrency test: 20 parallel spends against a balance that covers 5 must leave exactly 5 spent.
- No secrets in the repo. Helmet, CORS limited to the web domains, request size limits.
- Health check at `/health`. Dockerfile for DigitalOcean App Platform. GitHub Actions running lint, type check and tests on every push.

## 6. Milestones (build in this order)

1. **Foundation:** repo, Docker Compose, Prisma schema and migrations, config, error format, logging, OpenAPI, fake integrations, seed data, CI.
2. **Auth and profile:** OTP, Google and Apple, sessions, profile, sensitive fields, interests, preferences.
3. **Photos and verification:** uploads, moderation job, selfie liveness, location check, going live.
4. **Coins and payments:** products, settings, wallet ledger, spend service, RevenueCat and Paystack webhooks, starter coins.
5. **Discovery and connections:** picks, grid, nearby, pass, connect with coins, accept, expiry refunds, boost.
6. **Chat and notifications:** gateway, history, per-message coins, safety filters, FCM, in-app notifications.
7. **Safety, account and admin:** blocks, reports, moderation queue, export, deletion, admin API.
8. **Growth:** invites and rewards, profile share links, share images, app links.
9. **Coin market (flag off):** listings, web purchase, bank accounts, identity check, payouts.

Each milestone is done when its endpoints are in the OpenAPI docs, its tests pass and the seed data exercises it.
