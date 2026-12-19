import { parseEnv } from './env.schema';

const base = {
  DATABASE_URL: 'postgres://x',
  REDIS_URL: 'redis://x',
  JWT_ACCESS_SECRET: 's'.repeat(40),
  HASH_PEPPER: 'p'.repeat(40),
  DATA_ENCRYPTION_KEY: Buffer.alloc(32, 1).toString('base64'),
};

describe('parseEnv', () => {
  it('applies defaults and coerces types', () => {
    const env = parseEnv({
      ...base,
      PORT: '8080',
      CORS_ORIGINS: 'https://a.com, https://b.com',
      FEATURE_COIN_MARKET: 'true',
    });
    expect(env.PORT).toBe(8080);
    expect(env.CORS_ORIGINS).toEqual(['https://a.com', 'https://b.com']);
    expect(env.FEATURE_COIN_MARKET).toBe(true);
    expect(env.SMS_PROVIDER).toBe('fake');
    expect(env.JWT_ACCESS_TTL_SECONDS).toBe(900);
  });

  it('lists every invalid variable', () => {
    expect(() => parseEnv({ DATA_ENCRYPTION_KEY: 'short' })).toThrow(
      /DATABASE_URL[\s\S]*DATA_ENCRYPTION_KEY/,
    );
  });

  it('forbids a fixed OTP in production', () => {
    expect(() => parseEnv({ ...base, NODE_ENV: 'production', OTP_FAKE_CODE: '123456' })).toThrow(
      /OTP_FAKE_CODE/,
    );
  });

  it('forbids the logging fake SMS provider in production', () => {
    expect(() => parseEnv({ ...base, NODE_ENV: 'production' })).toThrow(/SMS_PROVIDER=fake/);
    expect(() =>
      parseEnv({ ...base, NODE_ENV: 'production', SMS_PROVIDER: 'termii', TERMII_API_KEY: 'k' }),
    ).not.toThrow(/SMS_PROVIDER/);
  });

  it('requires Termii credentials when Termii is selected', () => {
    expect(() => parseEnv({ ...base, SMS_PROVIDER: 'termii' })).toThrow(/TERMII_API_KEY/);
  });
});
