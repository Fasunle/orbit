import { randomBytes, randomUUID } from 'node:crypto';

import { JwtService } from '@nestjs/jwt';

import { CryptoService } from '../../common/crypto/crypto.service';
import type { AppConfig } from '../../config/app-config';
import type { Session } from '../../database/models';
import { TokenService } from './token.service';

type Row = Record<string, unknown> & { id: string };

/** Just enough of the Sequelize model API for TokenService, backed by an array. */
function fakeSessions() {
  const rows: Row[] = [];
  const matches = (row: Row, where: Record<string, unknown>) =>
    // Operator objects (e.g. { [Op.gt]: date }) are treated as always matching.
    Object.entries(where).every(([k, v]) =>
      v !== null && typeof v === 'object' && !(v instanceof Date) ? true : (row[k] ?? null) === v,
    );
  return {
    rows,
    create: (values: Record<string, unknown>) => {
      const row = { id: randomUUID(), revokedAt: null, rotatedAt: null, ...values };
      rows.push(row);
      return Promise.resolve(row);
    },
    findOne: ({ where }: { where: Record<string, unknown> }) =>
      Promise.resolve(rows.find((r) => matches(r, where)) ?? null),
    findAll: ({ where }: { where: Record<string, unknown> }) =>
      Promise.resolve(rows.filter((r) => matches(r, where))),
    update: (values: Record<string, unknown>, { where }: { where: Record<string, unknown> }) => {
      const hit = rows.filter((r) => matches(r, where));
      hit.forEach((r) => Object.assign(r, values));
      return Promise.resolve([hit.length]);
    },
  };
}

function setup() {
  const env: Record<string, unknown> = {
    JWT_ACCESS_TTL_SECONDS: 900,
    REFRESH_TOKEN_TTL_DAYS: 30,
    SIGNUP_TOKEN_TTL_SECONDS: 900,
    DATA_ENCRYPTION_KEY: randomBytes(32).toString('base64'),
    HASH_PEPPER: 'p'.repeat(40),
  };
  const config = { get: (k: string) => env[k] } as unknown as AppConfig;
  const denied = new Set<string>();
  const redis = {
    exists: (key: string) => Promise.resolve(denied.has(key) ? 1 : 0),
    pipeline: () => {
      const ops: string[] = [];
      const p = {
        set: (key: string) => (ops.push(key), p),
        exec: () => (ops.forEach((k) => denied.add(k)), Promise.resolve([])),
      };
      return p;
    },
  };
  const sessions = fakeSessions();
  const jwt = new JwtService({
    secret: 's'.repeat(40),
    signOptions: { issuer: 'orbit' },
    verifyOptions: { issuer: 'orbit' },
  });
  const service = new TokenService(
    jwt,
    config,
    new CryptoService(config),
    sessions as unknown as typeof Session,
    redis as never,
  );
  return { service, sessions };
}

describe('TokenService', () => {
  const ctx = { deviceId: 'device-1', ip: '127.0.0.1', userAgent: 'jest' };

  it('issues an access token that verifies to the user and session', async () => {
    const { service } = setup();
    const pair = await service.issue('user-1', ctx);
    const claims = await service.verifyAccess(pair.accessToken);
    expect(claims.userId).toBe('user-1');
    expect(claims.sessionId).toBeDefined();
  });

  it('rotates a refresh token within the same family', async () => {
    const { service, sessions } = setup();
    const first = await service.issue('user-1', ctx);
    const second = await service.rotate(first.refreshToken, {});
    expect(second.refreshToken).not.toBe(first.refreshToken);
    expect(sessions.rows).toHaveLength(2);
    expect(sessions.rows[0].familyId).toBe(sessions.rows[1].familyId);
    expect(sessions.rows[0].revokedReason).toBe('rotated');
  });

  it('revokes the device and the old access token when a rotated token is reused', async () => {
    const { service, sessions } = setup();
    const first = await service.issue('user-1', ctx);
    const second = await service.rotate(first.refreshToken, {});

    await expect(service.rotate(first.refreshToken, {})).rejects.toMatchObject({
      code: 'REFRESH_TOKEN_REUSED',
    });
    expect(sessions.rows.every((r) => r.revokedAt !== null)).toBe(true);
    await expect(service.verifyAccess(second.accessToken)).rejects.toMatchObject({ code: 'UNAUTHENTICATED' });
  });

  it('rejects signup tokens used as access tokens', async () => {
    const { service } = setup();
    const signup = service.signSignupToken({ phone: '+2348031234567' });
    await expect(service.verifyAccess(signup)).rejects.toMatchObject({ code: 'UNAUTHENTICATED' });
    await expect(service.verifySignupToken(signup)).resolves.toMatchObject({ phone: '+2348031234567' });
  });
});
