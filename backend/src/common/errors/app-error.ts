import { HttpStatus } from '@nestjs/common';

/**
 * Every machine-readable error code the API can return. The Flutter app switches on these,
 * so codes are part of the public contract: add new ones, never rename.
 */
export const ErrorCode = {
  VALIDATION_FAILED: HttpStatus.BAD_REQUEST,
  BAD_REQUEST: HttpStatus.BAD_REQUEST,
  UNAUTHENTICATED: HttpStatus.UNAUTHORIZED,
  INVALID_TOKEN: HttpStatus.UNAUTHORIZED,
  REFRESH_TOKEN_REUSED: HttpStatus.UNAUTHORIZED,
  FORBIDDEN: HttpStatus.FORBIDDEN,
  ACCOUNT_SUSPENDED: HttpStatus.FORBIDDEN,
  ACCOUNT_BANNED: HttpStatus.FORBIDDEN,
  NOT_FOUND: HttpStatus.NOT_FOUND,
  CONFLICT: HttpStatus.CONFLICT,
  INSUFFICIENT_COINS: HttpStatus.PAYMENT_REQUIRED,
  PAYLOAD_TOO_LARGE: HttpStatus.PAYLOAD_TOO_LARGE,
  RATE_LIMITED: HttpStatus.TOO_MANY_REQUESTS,
  OTP_INVALID: HttpStatus.BAD_REQUEST,
  OTP_EXPIRED: HttpStatus.BAD_REQUEST,
  OTP_TOO_MANY_ATTEMPTS: HttpStatus.TOO_MANY_REQUESTS,
  PHONE_INVALID: HttpStatus.BAD_REQUEST,
  PHONE_TAKEN: HttpStatus.CONFLICT,
  UNDERAGE: HttpStatus.FORBIDDEN,
  TERMS_NOT_ACCEPTED: HttpStatus.BAD_REQUEST,
  IMMUTABLE_FIELD: HttpStatus.CONFLICT,
  PHOTO_LIMIT_REACHED: HttpStatus.CONFLICT,
  MIN_PHOTOS_REQUIRED: HttpStatus.CONFLICT,
  UPLOAD_INVALID: HttpStatus.UNPROCESSABLE_ENTITY,
  FEATURE_DISABLED: HttpStatus.NOT_FOUND,
  PROVIDER_ERROR: HttpStatus.BAD_GATEWAY,
  INTERNAL: HttpStatus.INTERNAL_SERVER_ERROR,
} as const satisfies Record<string, HttpStatus>;

export type ErrorCode = keyof typeof ErrorCode;

export interface ErrorBody {
  error: { code: ErrorCode; message: string; details: Record<string, unknown> };
}

/** Domain error. Throw this from services; the global filter maps it to the standard error shape. */
export class AppError extends Error {
  readonly status: HttpStatus;

  constructor(
    readonly code: ErrorCode,
    message?: string,
    readonly details: Record<string, unknown> = {},
  ) {
    super(message ?? code);
    this.name = 'AppError';
    this.status = ErrorCode[code];
  }

  toBody(): ErrorBody {
    return { error: { code: this.code, message: this.message, details: this.details } };
  }
}
