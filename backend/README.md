# ORBIT backend

NestJS 11 · PostgreSQL 16 + PostGIS · Redis 7 · BullMQ · Sequelize (sequelize-typescript).
The full product and API spec lives in [`../ai-docs/orbit_backend.md`](../ai-docs/orbit_backend.md).

## Run locally

Requirements: Node 22, plus Postgres 16 with PostGIS and Redis 7.

```bash
docker compose up -d            # postgres (with orbit + orbit_test databases) and redis, bound to localhost
cp .env.example .env            # every integration defaults to a fake: no third-party accounts needed
npm ci
npm run db:migrate
npm run db:seed                 # interests, products, settings, 30 active demo users around Lagos
npm run start:dev
```

- API: `http://localhost:3000/v1/...`
- Swagger UI: `http://localhost:3000/docs`; OpenAPI JSON: `/docs/openapi.json`
- Health: `GET /health`

Without Docker, point `DATABASE_URL` / `REDIS_URL` at any Postgres+PostGIS and Redis instance.
`scripts/wsl-services.sh` starts both in user space inside WSL (localhost only).

With `OTP_FAKE_CODE=123456` in `.env`, every OTP is `123456`. Demo users have the phones
`+2348000000001` to `+2348000000030`.

## Photo uploads (client → Cloudinary)

File bytes never pass through the API. The client uploads straight to Cloudinary using a
short-lived signature the server issues for a public id the server chooses.

1. `POST /v1/me/photos/upload-signature` reserves a photo and returns
   `{ photoId, upload: { uploadUrl, fields, expiresAt }, maxBytes }`.
2. The client sends `multipart/form-data` to `upload.uploadUrl` with `file` plus **every entry
   of `upload.fields`, unchanged**. Any change invalidates the signature.
3. The client sends Cloudinary's JSON response as-is to `POST /v1/me/photos/{photoId}/confirm`.
   The server checks Cloudinary's response `signature` with the API secret, then checks the
   public id and the size, and stores the asset metadata. Unknown fields are ignored. URLs
   from the client are never trusted.
4. The photo is `pending` until the background moderation job sets it to `approved`,
   `rejected` (the asset is then deleted from Cloudinary) or `in_review`.

Assets are uploaded as `type=authenticated`. They can only be viewed through the signed,
versioned delivery URLs the API returns (`urls.display`, `urls.thumb`).

Other endpoints: `GET /v1/me/photos`, `PUT /v1/me/photos/order`, `DELETE /v1/me/photos/{id}`.

To use a real Cloudinary account, set `MEDIA_PROVIDER=cloudinary` and the `CLOUDINARY_*`
variables. `CLOUDINARY_SIGNATURE_ALGORITHM` must match the account setting.

## Tests

```bash
npm run test:unit   # fast, no I/O
npm run test:int    # real HTTP + Postgres + Redis + BullMQ workers
npm run test:cov    # everything, with a 75% global coverage gate (statements, branches, functions, lines)
```

Integration tests boot the real `AppModule` and use the same HTTP configuration as
production (`configureApp`). Only third-party APIs are faked (SMS, Cloudinary network calls,
face detection). Before the run they drop and re-migrate `TEST_DATABASE_URL`, which must
end in `_test`. Default: `postgres://orbit:orbit@127.0.0.1:5432/orbit_test` and Redis DB 15.
Helpers live in `test/support` (`createTestApp`, `signUpWithPhone`, `eventually`).

## Conventions

- **Errors**: always `{ "error": { "code", "message", "details" } }`. Codes are listed in
  `src/common/errors/app-error.ts` and in the OpenAPI description.
- **Validation**: unknown body fields are rejected unless the DTO is marked
  `@AllowUnknownFields()`, which is only for third-party payloads.
- **Docs**: the `@nestjs/swagger` CLI plugin reads DTO types and JSDoc comments. Each
  route declares `@ApiOperation` and `@ApiErrors(...)`. A test checks that every operation
  has a summary, a tag, a success response and documented errors.
- **Migrations**: raw SQL in `src/database/migrations`, each with a working `down`.
  `npm run db:migrate:create -- <name>`.
- **Money**: integer coins and kobo only.

## IDE tip

Exclude `node_modules`, `dist` and `coverage` from indexing (Android Studio / IntelliJ:
right-click → _Mark Directory as_ → _Excluded_). Indexing them makes the IDE freeze.
