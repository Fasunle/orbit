import { applyDecorators } from '@nestjs/common';
import { ApiExtraModels, ApiProperty, ApiResponse, getSchemaPath } from '@nestjs/swagger';

import { ErrorCode } from '../common/errors/app-error';

export class ErrorDetailsSchema {
  @ApiProperty({ enum: Object.keys(ErrorCode), example: 'VALIDATION_FAILED' })
  code!: string;

  @ApiProperty({ example: 'Request validation failed' })
  message!: string;

  @ApiProperty({ type: 'object', additionalProperties: true, example: {} })
  details!: Record<string, unknown>;
}

/** The single error envelope every endpoint uses. */
export class ErrorResponse {
  @ApiProperty({ type: ErrorDetailsSchema })
  error!: ErrorDetailsSchema;
}

type Code = keyof typeof ErrorCode;

const DEFAULT_DESCRIPTION: Partial<Record<number, string>> = {
  400: 'Invalid request',
  401: 'Missing, invalid or expired credentials',
  402: 'Not enough coins',
  403: 'Not allowed',
  404: 'Not found',
  409: 'Conflicts with the current state',
  422: 'Semantically invalid',
  429: 'Rate limited; see `details.retryAfterSeconds`',
};

/**
 * Documents the error responses an endpoint can return, grouped by HTTP status, listing the
 * possible `error.code` values for each. Every route should declare its errors with this.
 */
export function ApiErrors(...codes: Code[]): MethodDecorator & ClassDecorator {
  const byStatus = new Map<number, Code[]>();
  for (const code of new Set<Code>(['VALIDATION_FAILED', ...codes])) {
    const status = ErrorCode[code];
    byStatus.set(status, [...(byStatus.get(status) ?? []), code]);
  }
  return applyDecorators(
    ApiExtraModels(ErrorResponse),
    ...[...byStatus.entries()].map(([status, list]) =>
      ApiResponse({
        status,
        description: `${DEFAULT_DESCRIPTION[status] ?? 'Error'}. Codes: ${list.map((c) => `\`${c}\``).join(', ')}`,
        schema: {
          allOf: [
            { $ref: getSchemaPath(ErrorResponse) },
            { properties: { error: { properties: { code: { type: 'string', enum: list } } } } },
          ],
        },
      }),
    ),
  );
}

/** Errors any authenticated route can return. */
export const AUTHED: Code[] = ['UNAUTHENTICATED'];
