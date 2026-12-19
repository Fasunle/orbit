import { createParamDecorator, type ExecutionContext } from '@nestjs/common';
import { registerDecorator, type ValidationOptions } from 'class-validator';
import type { Request } from 'express';

import { isLocalDate, normalizeTimeZone } from './time-zone';

/**
 * Clients send the device's IANA zone on every request, e.g. `X-Time-Zone: Africa/Lagos`
 * (`Intl.DateTimeFormat().resolvedOptions().timeZone` on web/React Native,
 * `TimeZone.getDefault().id` on Android, `TimeZone.current.identifier` on iOS).
 * The server stores it on the user, so background jobs know the user's zone too.
 */
export const TIME_ZONE_HEADER = 'x-time-zone';

/** The canonical zone from the request header, or null if it's missing or not a zone. */
export function headerTimeZone(req: Pick<Request, 'get'>): string | null {
  return normalizeTimeZone(req.get(TIME_ZONE_HEADER));
}

/**
 * The time zone the client reported for this request, or null. Resolve the fallback with
 * `TimeService.zone()`. For signed-in users prefer the stored `user.timeZone`, which the
 * sync interceptor keeps up to date from this same header.
 */
export const RequestTimeZone = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): string | null => headerTimeZone(ctx.switchToHttp().getRequest<Request>()),
);

/** A real calendar date in `YYYY-MM-DD` form (`2023-02-30` fails). */
export function IsLocalDate(options?: ValidationOptions): PropertyDecorator {
  return (target, propertyName) =>
    registerDecorator({
      name: 'isLocalDate',
      target: target.constructor,
      propertyName: String(propertyName),
      options: { message: `${String(propertyName)} must be a calendar date (YYYY-MM-DD)`, ...options },
      validator: { validate: (value: unknown) => isLocalDate(value) },
    });
}
