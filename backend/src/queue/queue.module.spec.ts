import { bullConnection } from './queue.module';

describe('bullConnection', () => {
  it('parses a plain local URL with defaults', () => {
    expect(bullConnection('redis://localhost')).toEqual({
      host: 'localhost',
      port: 6379,
      username: undefined,
      password: undefined,
      db: 0,
      tls: undefined,
      maxRetriesPerRequest: null,
    });
  });

  it('parses credentials, database and TLS', () => {
    expect(bullConnection('rediss://default:p%40ss@cache.example.com:6380/3')).toEqual({
      host: 'cache.example.com',
      port: 6380,
      username: 'default',
      password: 'p@ss',
      db: 3,
      tls: {},
      maxRetriesPerRequest: null,
    });
  });
});
