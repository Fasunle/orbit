import {
  type ArgumentsHost,
  Catch,
  type ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import * as Sentry from '@sentry/nestjs';
import type { Response } from 'express';
import { UniqueConstraintError } from 'sequelize';

import { AppError, type ErrorBody, type ErrorCode } from './app-error';

const STATUS_TO_CODE: Partial<Record<number, ErrorCode>> = {
  400: 'BAD_REQUEST',
  401: 'UNAUTHENTICATED',
  403: 'FORBIDDEN',
  404: 'NOT_FOUND',
  409: 'CONFLICT',
  413: 'PAYLOAD_TOO_LARGE',
  415: 'BAD_REQUEST',
  422: 'UPLOAD_INVALID',
  429: 'RATE_LIMITED',
};

/** Errors from body-parser and other `http-errors` users that are safe to show the client. */
interface ExposedHttpError {
  status: number;
  expose: true;
  message: string;
}

function isExposedHttpError(err: unknown): err is ExposedHttpError {
  return (
    typeof err === 'object' &&
    err !== null &&
    (err as { expose?: unknown }).expose === true &&
    typeof (err as { status?: unknown }).status === 'number'
  );
}

/** Maps every thrown error to `{ error: { code, message, details } }`. */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger('Exceptions');

  catch(exception: unknown, host: ArgumentsHost): void {
    if (host.getType() !== 'http') throw exception;
    const res = host.switchToHttp().getResponse<Response>();
    const { status, body } = this.toResponse(exception);
    if (status >= 500) {
      Sentry.captureException(exception);
      this.logger.error(exception instanceof Error ? exception.stack : String(exception));
    }
    res.status(status).json(body);
  }

  private toResponse(exception: unknown): { status: number; body: ErrorBody } {
    if (exception instanceof AppError) return { status: exception.status, body: exception.toBody() };

    if (exception instanceof UniqueConstraintError) {
      return { status: HttpStatus.CONFLICT, body: body('CONFLICT', 'Resource already exists') };
    }

    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const response = exception.getResponse();
      const message =
        typeof response === 'object' && response !== null && 'message' in response
          ? response.message
          : exception.message;
      // class-validator produces an array of messages.
      if (Array.isArray(message)) {
        return { status, body: body('VALIDATION_FAILED', 'Request validation failed', { fields: message }) };
      }
      return { status, body: body(STATUS_TO_CODE[status] ?? 'INTERNAL', String(message)) };
    }

    // Malformed JSON (400), payload over the size limit (413), unsupported charset (415)...
    if (isExposedHttpError(exception) && exception.status < 500) {
      return {
        status: exception.status,
        body: body(STATUS_TO_CODE[exception.status] ?? 'BAD_REQUEST', exception.message),
      };
    }

    return { status: HttpStatus.INTERNAL_SERVER_ERROR, body: body('INTERNAL', 'Something went wrong') };
  }
}

function body(code: ErrorCode, message: string, details: Record<string, unknown> = {}): ErrorBody {
  return { error: { code, message, details } };
}
