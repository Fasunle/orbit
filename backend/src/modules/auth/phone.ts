import { parsePhoneNumberFromString } from 'libphonenumber-js';

import { AppError } from '../../common/errors/app-error';

/** Normalises user input to E.164, treating local numbers as Nigerian (e.g. 0803… → +234803…). */
export function normalizePhone(input: string): string {
  const parsed = parsePhoneNumberFromString(input.trim(), 'NG');
  if (!parsed?.isValid()) throw new AppError('PHONE_INVALID', 'Enter a valid phone number');
  return parsed.number;
}

/** For logs: never log a full phone number. */
export function maskPhone(e164: string): string {
  return `${e164.slice(0, 4)}***${e164.slice(-2)}`;
}
