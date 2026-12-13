import { AppError } from '../../common/errors/app-error';
import { maskPhone, normalizePhone } from './phone';

describe('normalizePhone', () => {
  it.each([
    ['08031234567', '+2348031234567'],
    ['+234 803 123 4567', '+2348031234567'],
    ['2348031234567', '+2348031234567'],
    ['+447911123456', '+447911123456'],
  ])('normalises %s', (input, expected) => {
    expect(normalizePhone(input)).toBe(expected);
  });

  it('rejects garbage with PHONE_INVALID', () => {
    expect(() => normalizePhone('12345')).toThrow(AppError);
    try {
      normalizePhone('not a phone');
    } catch (err) {
      expect((err as AppError).code).toBe('PHONE_INVALID');
    }
  });

  it('masks numbers for logs', () => {
    expect(maskPhone('+2348031234567')).toBe('+234***67');
  });
});
