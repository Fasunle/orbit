import { type INestApplication, VersioningType } from '@nestjs/common';
import type { NestExpressApplication } from '@nestjs/platform-express';
import helmet from 'helmet';
import { Logger } from 'nestjs-pino';

import { AppValidationPipe } from './common/http/validation';
import { AppConfig } from './config/app-config';
import { setupOpenApi } from './docs/openapi';

/**
 * Applies every cross-cutting HTTP concern. Shared by `main.ts` and integration tests so
 * the app under test is configured exactly like production.
 */
export function configureApp(app: NestExpressApplication): INestApplication {
  const config = app.get(AppConfig);

  app.useLogger(app.get(Logger));
  app.enableShutdownHooks();
  if (config.get('TRUST_PROXY')) app.set('trust proxy', 1);
  app.disable('x-powered-by');

  app.use(helmet());
  app.enableCors({
    origin: config.get('CORS_ORIGINS').length > 0 ? config.get('CORS_ORIGINS') : false,
    credentials: true,
  });
  // Files never pass through the API (clients upload straight to Cloudinary), so JSON
  // bodies stay small.
  app.useBodyParser('json', { limit: '100kb' });
  app.useBodyParser('urlencoded', { limit: '100kb', extended: false });

  app.enableVersioning({ type: VersioningType.URI, defaultVersion: '1' });
  app.useGlobalPipes(new AppValidationPipe());

  if (config.get('DOCS_ENABLED')) setupOpenApi(app);
  return app;
}
