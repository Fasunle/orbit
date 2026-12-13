import { type INestApplication, ValidationPipe, VersioningType } from '@nestjs/common';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { Logger } from 'nestjs-pino';

import { AppError } from './common/errors/app-error';
import { AppConfig } from './config/app-config';

/**
 * Applies every cross-cutting HTTP concern. Shared by `main.ts` and e2e tests so the
 * app under test is configured exactly like production.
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
  // Raw body is kept for webhook signature checks; JSON is capped well below upload sizes
  // (photos go straight to storage through signed URLs).
  app.useBodyParser('json', { limit: '100kb' });
  app.useBodyParser('urlencoded', { limit: '100kb', extended: false });

  app.enableVersioning({ type: VersioningType.URI, defaultVersion: '1' });
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      transformOptions: { enableImplicitConversion: false },
      exceptionFactory: (errors) =>
        new AppError('VALIDATION_FAILED', 'Request validation failed', {
          fields: errors.map((e) => ({ field: e.property, errors: Object.values(e.constraints ?? {}) })),
        }),
    }),
  );

  const doc = new DocumentBuilder()
    .setTitle('ORBIT API')
    .setDescription(
      'Errors always use `{ "error": { "code", "message", "details" } }`. Coins are integers; money is in kobo.',
    )
    .setVersion('1')
    .addBearerAuth()
    .build();
  SwaggerModule.setup('docs', app, () => SwaggerModule.createDocument(app, doc), {
    jsonDocumentUrl: 'docs/openapi.json',
  });

  return app;
}
