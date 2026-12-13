/**
 * Environment for integration tests. Point TEST_DATABASE_URL / TEST_REDIS_URL at any
 * Postgres 16 + PostGIS and Redis 7 (docker compose, CI service containers, or
 * scripts/wsl-services.sh). The database name must end in `_test`: it is wiped.
 */
const defaults: Record<string, string> = {
  NODE_ENV: 'test',
  LOG_LEVEL: 'silent',
  DATABASE_URL: process.env.TEST_DATABASE_URL ?? 'postgres://orbit:orbit@127.0.0.1:5432/orbit_test',
  REDIS_URL: process.env.TEST_REDIS_URL ?? 'redis://127.0.0.1:6379/15',
  JWT_ACCESS_SECRET: 'integration-test-jwt-secret-integration-test',
  HASH_PEPPER: 'integration-test-pepper-integration-test-pepper',
  DATA_ENCRYPTION_KEY: Buffer.alloc(32, 7).toString('base64'),
  SMS_PROVIDER: 'fake',
  SOCIAL_AUTH_PROVIDER: 'fake',
  MEDIA_PROVIDER: 'fake',
  FACE_PROVIDER: 'fake',
  QUEUE_WORKERS_ENABLED: 'true',
  DOCS_ENABLED: 'true',
};

for (const [key, value] of Object.entries(defaults)) {
  // Integration tests always use their own database URLs, never the developer's .env values.
  if (key === 'DATABASE_URL' || key === 'REDIS_URL' || process.env[key] === undefined)
    process.env[key] = value;
}
// Exercise real random OTP codes; tests read them from the fake SMS outbox.
delete process.env.OTP_FAKE_CODE;

export function assertTestDatabase(url: string): void {
  const name = new URL(url).pathname.slice(1);
  if (!name.endsWith('_test')) {
    throw new Error(
      `Refusing to run integration tests against "${name}": the database name must end in _test`,
    );
  }
}
