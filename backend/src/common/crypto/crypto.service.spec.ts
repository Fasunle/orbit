import { randomBytes } from 'node:crypto';

import type { AppConfig } from '../../config/app-config';
import { CryptoService } from './crypto.service';

function makeService(): CryptoService {
  const values: Record<string, string> = {
    DATA_ENCRYPTION_KEY: randomBytes(32).toString('base64'),
    HASH_PEPPER: 'x'.repeat(40),
  };
  return new CryptoService({ get: (k: string) => values[k] } as unknown as AppConfig);
}

describe('CryptoService', () => {
  const crypto = makeService();

  it('round-trips AES-GCM encryption with a random IV', () => {
    const a = crypto.encrypt('Christianity');
    const b = crypto.encrypt('Christianity');
    expect(a.equals(b)).toBe(false);
    expect(crypto.decrypt(a)).toBe('Christianity');
  });

  it('rejects tampered ciphertext', () => {
    const payload = crypto.encrypt('Nigerian');
    payload[payload.length - 1] ^= 0xff;
    expect(() => crypto.decrypt(payload)).toThrow();
  });

  it('produces normalised, purpose-scoped blind indexes', () => {
    expect(crypto.blindIndex('religion', ' Islam ')).toBe(crypto.blindIndex('religion', 'islam'));
    expect(crypto.blindIndex('religion', 'islam')).not.toBe(crypto.blindIndex('nationality', 'islam'));
  });

  it('generates zero-padded numeric codes', () => {
    for (let i = 0; i < 50; i++) expect(crypto.numericCode(6)).toMatch(/^\d{6}$/);
  });
});
