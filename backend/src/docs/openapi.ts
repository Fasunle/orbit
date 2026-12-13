import type { INestApplication } from '@nestjs/common';
import { DocumentBuilder, type OpenAPIObject, SwaggerModule } from '@nestjs/swagger';

import { ErrorCode } from '../common/errors/app-error';
import { ErrorDetailsSchema, ErrorResponse } from './error-response';

const DESCRIPTION = `
ORBIT meetup app API.

**Conventions**
- Authenticate with \`Authorization: Bearer <accessToken>\` (15 minutes). Renew with \`POST /v1/auth/refresh\`.
- Every error has the same shape: \`{ "error": { "code", "message", "details" } }\`. Switch on \`code\`, never on \`message\`.
- Coins are whole numbers; money is in kobo. Times are ISO 8601 UTC.
- Media never passes through this API: clients upload straight to Cloudinary with a signature from
  \`POST /v1/me/photos/upload-signature\`, then confirm the upload.

**Error codes**
${Object.entries(ErrorCode)
  .map(([code, status]) => `- \`${code}\` (${status})`)
  .join('\n')}
`.trim();

export function buildOpenApiDocument(app: INestApplication): OpenAPIObject {
  const config = new DocumentBuilder()
    .setTitle('ORBIT API')
    .setDescription(DESCRIPTION)
    .setVersion('1')
    .addBearerAuth({ type: 'http', scheme: 'bearer', bearerFormat: 'JWT' })
    .addTag('auth', 'Phone OTP, Google and Apple sign-in, sessions')
    .addTag('profile', 'Own profile, interests and discovery preferences')
    .addTag('photos', 'Profile photos uploaded directly to Cloudinary')
    .addTag('health', 'Liveness and dependency checks')
    .build();
  return SwaggerModule.createDocument(app, config, {
    extraModels: [ErrorResponse, ErrorDetailsSchema],
    operationIdFactory: (controller, method) => `${controller.replace(/Controller$/, '')}_${method}`,
  });
}

export function setupOpenApi(app: INestApplication): void {
  SwaggerModule.setup('docs', app, () => buildOpenApiDocument(app), {
    jsonDocumentUrl: 'docs/openapi.json',
    swaggerOptions: { persistAuthorization: true, displayRequestDuration: true },
  });
}
