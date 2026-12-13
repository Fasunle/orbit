import {
  type ArgumentMetadata,
  Injectable,
  type PipeTransform,
  ValidationPipe,
  type ValidationPipeOptions,
} from '@nestjs/common';
import type { ValidationError } from 'class-validator';

import { AppError } from '../errors/app-error';

const ALLOW_UNKNOWN = Symbol('validation:allowUnknownFields');

/**
 * Opt-out of the global "reject unknown fields" rule for one DTO: unknown fields are
 * stripped instead. Use only for payloads forwarded from third parties (e.g. a Cloudinary
 * upload response) whose shape we don't control.
 */
export const AllowUnknownFields = (): ClassDecorator => (target) => {
  Reflect.defineMetadata(ALLOW_UNKNOWN, true, target);
};

function flatten(errors: ValidationError[], parent = ''): Array<{ field: string; errors: string[] }> {
  return errors.flatMap((e) => {
    const field = parent ? `${parent}.${e.property}` : e.property;
    const own = e.constraints ? [{ field, errors: Object.values(e.constraints) }] : [];
    return [...own, ...flatten(e.children ?? [], field)];
  });
}

const base: ValidationPipeOptions = {
  whitelist: true,
  transform: true,
  transformOptions: { enableImplicitConversion: false },
  exceptionFactory: (errors) =>
    new AppError('VALIDATION_FAILED', 'Request validation failed', { fields: flatten(errors) }),
};

/** Global validation: strict by default, lenient for DTOs marked `@AllowUnknownFields()`. */
@Injectable()
export class AppValidationPipe implements PipeTransform {
  private readonly strict = new ValidationPipe({ ...base, forbidNonWhitelisted: true });
  private readonly lenient = new ValidationPipe({ ...base, forbidNonWhitelisted: false });

  transform(value: unknown, metadata: ArgumentMetadata): unknown {
    const lenient =
      metadata.metatype !== undefined && Reflect.getMetadata(ALLOW_UNKNOWN, metadata.metatype) === true;
    return (lenient ? this.lenient : this.strict).transform(value, metadata);
  }
}
