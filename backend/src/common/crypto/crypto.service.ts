import {
  createCipheriv,
  createDecipheriv,
  createHash,
  createHmac,
  randomBytes,
  randomInt,
  timingSafeEqual,
} from 'node:crypto';

import { Global, Injectable, Module } from '@nestjs/common';

import { AppConfig } from '../../config/app-config';

const IV_BYTES = 12;
const TAG_BYTES = 16;
/** Leading byte of every ciphertext so the format can change later without a big-bang migration. */
const FORMAT_V1 = 0x01;

/**
 * Application-level cryptography: column encryption (AES-256-GCM), keyed hashes for
 * secrets we only compare (OTP codes, blind indexes) and opaque random tokens.
 */
@Injectable()
export class CryptoService {
  private readonly key: Buffer;
  private readonly pepper: string;

  constructor(config: AppConfig) {
    this.key = Buffer.from(config.get('DATA_ENCRYPTION_KEY'), 'base64');
    this.pepper = config.get('HASH_PEPPER');
  }

  /** Encrypts a UTF-8 string. Output: version(1) | iv(12) | tag(16) | ciphertext. */
  encrypt(plaintext: string): Buffer {
    const iv = randomBytes(IV_BYTES);
    const cipher = createCipheriv('aes-256-gcm', this.key, iv);
    const ciphertext = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
    return Buffer.concat([Buffer.from([FORMAT_V1]), iv, cipher.getAuthTag(), ciphertext]);
  }

  decrypt(payload: Buffer): string {
    if (payload[0] !== FORMAT_V1) throw new Error('Unknown ciphertext format');
    const iv = payload.subarray(1, 1 + IV_BYTES);
    const tag = payload.subarray(1 + IV_BYTES, 1 + IV_BYTES + TAG_BYTES);
    const decipher = createDecipheriv('aes-256-gcm', this.key, iv);
    decipher.setAuthTag(tag);
    return Buffer.concat([
      decipher.update(payload.subarray(1 + IV_BYTES + TAG_BYTES)),
      decipher.final(),
    ]).toString('utf8');
  }

  encryptNullable(value: string | null | undefined): Buffer | null {
    return value == null ? null : this.encrypt(value);
  }

  decryptNullable(value: Buffer | null | undefined): string | null {
    return value == null ? null : this.decrypt(value);
  }

  /** Keyed hash, namespaced by purpose so the same input hashes differently per use. */
  hmac(purpose: string, value: string): string {
    return createHmac('sha256', this.pepper).update(`${purpose}:${value}`).digest('hex');
  }

  /**
   * Deterministic, normalised keyed hash of an encrypted field so it can still be
   * filtered with equality (e.g. preferences on religion) without decrypting.
   */
  blindIndex(field: string, value: string): string {
    return this.hmac(`bidx:${field}`, value.trim().toLowerCase());
  }

  /** Plain SHA-256 for high-entropy secrets (refresh tokens) where a pepper adds nothing. */
  sha256(value: string): string {
    return createHash('sha256').update(value).digest('hex');
  }

  safeEqualHex(a: string, b: string): boolean {
    const ab = Buffer.from(a, 'hex');
    const bb = Buffer.from(b, 'hex');
    return ab.length === bb.length && timingSafeEqual(ab, bb);
  }

  randomToken(bytes = 32): string {
    return randomBytes(bytes).toString('base64url');
  }

  numericCode(digits: number): string {
    return randomInt(0, 10 ** digits)
      .toString()
      .padStart(digits, '0');
  }
}

@Global()
@Module({ providers: [CryptoService], exports: [CryptoService] })
export class CryptoModule {}
