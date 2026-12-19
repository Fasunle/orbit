import type { CallHandler, ExecutionContext } from '@nestjs/common';
import { of } from 'rxjs';
import { Op } from 'sequelize';

import type { AuthUser } from '../../common/auth/auth.decorators';
import type { User } from '../../database/models';
import { TimeZoneSyncInterceptor } from './time-zone-sync.interceptor';

function httpContext(user: AuthUser | undefined, header: string | undefined): ExecutionContext {
  const req = { user, get: (name: string) => (name.toLowerCase() === 'x-time-zone' ? header : undefined) };
  return {
    getType: () => 'http',
    switchToHttp: () => ({ getRequest: () => req }),
  } as unknown as ExecutionContext;
}

describe('TimeZoneSyncInterceptor', () => {
  const next: CallHandler = { handle: () => of('ok') };
  const alice: AuthUser = { id: 'user-1', sessionId: 's-1' };
  let update: jest.Mock;
  let interceptor: TimeZoneSyncInterceptor;

  beforeEach(() => {
    update = jest.fn().mockResolvedValue([1]);
    interceptor = new TimeZoneSyncInterceptor({ update } as unknown as typeof User);
  });

  it('stores the canonical zone only when it differs', async () => {
    await interceptor.intercept(httpContext(alice, 'europe/london'), next);
    expect(update).toHaveBeenCalledWith(
      { timeZone: 'Europe/London' },
      { where: { id: 'user-1', timeZone: { [Op.ne]: 'Europe/London' } } },
    );
  });

  it('skips the write when this instance already saw the zone', async () => {
    await interceptor.intercept(httpContext(alice, 'Africa/Lagos'), next);
    await interceptor.intercept(httpContext(alice, 'Africa/Lagos'), next);
    expect(update).toHaveBeenCalledTimes(1);

    await interceptor.intercept(httpContext(alice, 'Europe/London'), next);
    expect(update).toHaveBeenCalledTimes(2);
  });

  it('ignores anonymous requests and missing or invalid headers', async () => {
    await interceptor.intercept(httpContext(undefined, 'Africa/Lagos'), next);
    await interceptor.intercept(httpContext(alice, undefined), next);
    await interceptor.intercept(httpContext(alice, '+01:00'), next);
    expect(update).not.toHaveBeenCalled();
  });

  it('never fails the request when the write fails, and retries next time', async () => {
    update.mockRejectedValueOnce(new Error('db down'));
    const result = await interceptor.intercept(httpContext(alice, 'Africa/Lagos'), next);
    await new Promise<void>((resolve) => result.subscribe({ complete: resolve }));

    await interceptor.intercept(httpContext(alice, 'Africa/Lagos'), next);
    expect(update).toHaveBeenCalledTimes(2);
  });
});
