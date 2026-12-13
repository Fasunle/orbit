import { type ArgumentsHost, BadRequestException, Logger, NotFoundException } from '@nestjs/common';

import { AllExceptionsFilter } from './all-exceptions.filter';
import { AppError } from './app-error';

function run(exception: unknown) {
  const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };
  const host = {
    getType: () => 'http',
    switchToHttp: () => ({ getResponse: () => res }),
  } as unknown as ArgumentsHost;
  new AllExceptionsFilter().catch(exception, host);
  return { status: res.status.mock.calls[0][0] as number, body: res.json.mock.calls[0][0] };
}

describe('AllExceptionsFilter', () => {
  it('maps AppError to its status and the standard shape', () => {
    const { status, body } = run(
      new AppError('INSUFFICIENT_COINS', 'Not enough coins', { required: 10, balance: 3 }),
    );
    expect(status).toBe(402);
    expect(body).toEqual({
      error: {
        code: 'INSUFFICIENT_COINS',
        message: 'Not enough coins',
        details: { required: 10, balance: 3 },
      },
    });
  });

  it('maps class-validator errors to VALIDATION_FAILED', () => {
    const { status, body } = run(new BadRequestException(['phone must be a string']));
    expect(status).toBe(400);
    expect(body.error.code).toBe('VALIDATION_FAILED');
    expect(body.error.details.fields).toEqual(['phone must be a string']);
  });

  it('maps Nest HTTP exceptions to a code', () => {
    expect(run(new NotFoundException()).body.error.code).toBe('NOT_FOUND');
  });

  it('hides internals of unknown errors', () => {
    jest.spyOn(Logger.prototype, 'error').mockImplementation(() => undefined);
    const { status, body } = run(new Error('db password is hunter2'));
    expect(status).toBe(500);
    expect(body.error).toEqual({ code: 'INTERNAL', message: 'Something went wrong', details: {} });
  });
});
