import { check } from './health.controller';

describe('health check()', () => {
  it('reports up with latency', async () => {
    const result = await check(() => Promise.resolve('PONG'));
    expect(result.status).toBe('up');
    expect(result.latencyMs).toBeGreaterThanOrEqual(0);
    expect(result).not.toHaveProperty('error');
  });

  it('reports down with the failure reason', async () => {
    await expect(check(() => Promise.reject(new Error('ECONNREFUSED')))).resolves.toMatchObject({
      status: 'down',
      error: 'ECONNREFUSED',
    });
  });

  it('reports down when the dependency hangs past the deadline', async () => {
    const result = await check(() => new Promise(() => undefined), 20);
    expect(result).toMatchObject({ status: 'down', error: 'timeout' });
  });
});
