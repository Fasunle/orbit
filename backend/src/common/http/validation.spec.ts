import 'reflect-metadata';

import type { ArgumentMetadata } from '@nestjs/common';
import { Type } from 'class-transformer';
import { IsInt, IsString, Min, ValidateNested } from 'class-validator';

import { AppError } from '../errors/app-error';
import { AllowUnknownFields, AppValidationPipe } from './validation';

class Address {
  @IsString() city!: string;
}

class StrictDto {
  @IsInt() @Min(1) count!: number;
  @ValidateNested() @Type(() => Address) address!: Address;
}

@AllowUnknownFields()
class LenientDto {
  @IsString() name!: string;
}

const pipe = new AppValidationPipe();
const meta = (metatype: ArgumentMetadata['metatype']): ArgumentMetadata => ({ type: 'body', metatype });

async function validationError(value: unknown, metatype: ArgumentMetadata['metatype']): Promise<AppError> {
  try {
    await pipe.transform(value, meta(metatype));
  } catch (err) {
    return err as AppError;
  }
  throw new Error('expected validation to fail');
}

describe('AppValidationPipe', () => {
  it('transforms valid input into DTO instances', async () => {
    const out = await pipe.transform({ count: 2, address: { city: 'Lagos' } }, meta(StrictDto));
    expect(out).toBeInstanceOf(StrictDto);
    expect((out as StrictDto).address).toBeInstanceOf(Address);
  });

  it('rejects unknown fields by default', async () => {
    const err = await validationError({ count: 2, address: { city: 'Lagos' }, admin: true }, StrictDto);
    expect(err).toBeInstanceOf(AppError);
    expect(err.code).toBe('VALIDATION_FAILED');
    expect(err.details).toEqual({
      fields: [{ field: 'admin', errors: [expect.stringContaining('should not exist')] }],
    });
  });

  it('flattens nested errors with dotted field paths', async () => {
    const err = await validationError({ count: 0, address: { city: 5 } }, StrictDto);
    const fields = (err.details as { fields: Array<{ field: string }> }).fields.map((f) => f.field);
    expect(fields).toEqual(['count', 'address.city']);
  });

  it('strips unknown fields for DTOs marked @AllowUnknownFields', async () => {
    const out = await pipe.transform({ name: 'x', secure_url: 'https://evil' }, meta(LenientDto));
    expect(out).toEqual(Object.assign(new LenientDto(), { name: 'x' }));
  });

  it('still validates known fields on lenient DTOs', async () => {
    const err = await validationError({ name: 1 }, LenientDto);
    expect(err.code).toBe('VALIDATION_FAILED');
  });

  it('passes through values without a DTO type', async () => {
    await expect(pipe.transform('abc', meta(undefined))).resolves.toBe('abc');
  });
});
