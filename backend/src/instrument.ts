import * as Sentry from '@sentry/nestjs';

// Must load before anything else so Sentry can instrument modules. No-op without a DSN.
if (process.env.SENTRY_DSN) {
  Sentry.init({
    dsn: process.env.SENTRY_DSN,
    environment: process.env.NODE_ENV,
    tracesSampleRate: 0.1,
  });
}
