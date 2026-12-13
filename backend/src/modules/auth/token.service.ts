import { randomUUID } from 'node:crypto';

import { Inject, Injectable } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { InjectModel } from '@nestjs/sequelize';
import type { Redis } from 'ioredis';
import { Op, type Transaction } from 'sequelize';

import { AppError } from '../../common/errors/app-error';
import { CryptoService } from '../../common/crypto/crypto.service';
import { AppConfig } from '../../config/app-config';
import { Session } from '../../database/models';
import { REDIS } from '../../redis/redis.constants';
import type { SocialIdentity } from '../../integrations/social/social-identity.provider';

export interface TokenPair {
  accessToken: string;
  accessTokenExpiresIn: number;
  refreshToken: string;
  refreshTokenExpiresAt: string;
}

export interface SessionContext {
  deviceId: string;
  userAgent?: string | null;
  ip?: string | null;
}

interface AccessClaims {
  sub: string;
  sid: string;
  typ: 'access';
}

/** Proves a phone number or social identity was verified, before an account exists. */
export interface SignupClaims {
  typ: 'signup';
  phone?: string;
  social?: Pick<SocialIdentity, 'provider' | 'sub' | 'email' | 'emailVerified'>;
}

const REVOKED_KEY = (sid: string) => `auth:revoked:${sid}`;

/**
 * Issues JWT access tokens and opaque, rotating refresh tokens.
 *
 * Refresh tokens are stored hashed, one row per issue. Each refresh revokes the presented row
 * and creates a new one in the same family. Presenting an already-rotated token means it was
 * stolen or replayed, so every session on that device is revoked.
 *
 * Access tokens stay stateless; revoked session ids go on a Redis deny list that lives as long
 * as the longest access token, so logout and bans take effect immediately.
 */
@Injectable()
export class TokenService {
  constructor(
    private readonly jwt: JwtService,
    private readonly config: AppConfig,
    private readonly crypto: CryptoService,
    @InjectModel(Session) private readonly sessions: typeof Session,
    @Inject(REDIS) private readonly redis: Redis,
  ) {}

  async issue(
    userId: string,
    ctx: SessionContext,
    opts: { familyId?: string; transaction?: Transaction } = {},
  ) {
    const refreshToken = this.crypto.randomToken(32);
    const expiresAt = new Date(Date.now() + this.config.get('REFRESH_TOKEN_TTL_DAYS') * 86_400_000);
    const session = await this.sessions.create(
      {
        userId,
        familyId: opts.familyId ?? randomUUID(),
        deviceId: ctx.deviceId,
        refreshTokenHash: this.crypto.sha256(refreshToken),
        userAgent: ctx.userAgent?.slice(0, 512) ?? null,
        ip: ctx.ip ?? null,
        expiresAt,
      },
      { transaction: opts.transaction },
    );
    return this.pair(userId, session.id, refreshToken, expiresAt);
  }

  async rotate(refreshToken: string, ctx: Omit<SessionContext, 'deviceId'>): Promise<TokenPair> {
    const session = await this.sessions.findOne({
      where: { refreshTokenHash: this.crypto.sha256(refreshToken) },
    });
    if (!session) throw new AppError('INVALID_TOKEN', 'Invalid refresh token');

    if (session.revokedAt) {
      if (session.rotatedAt) await this.revokeDevice(session.userId, session.deviceId, 'refresh_reuse');
      throw new AppError(
        session.rotatedAt ? 'REFRESH_TOKEN_REUSED' : 'INVALID_TOKEN',
        'Session ended, sign in again',
      );
    }
    if (session.expiresAt.getTime() <= Date.now()) throw new AppError('INVALID_TOKEN', 'Session expired');

    // Conditional update makes two concurrent refreshes with the same token race safely:
    // exactly one wins, the other is treated as reuse.
    const now = new Date();
    const [updated] = await this.sessions.update(
      { rotatedAt: now, revokedAt: now, revokedReason: 'rotated' },
      { where: { id: session.id, revokedAt: null } },
    );
    if (updated === 0) {
      await this.revokeDevice(session.userId, session.deviceId, 'refresh_reuse');
      throw new AppError('REFRESH_TOKEN_REUSED', 'Session ended, sign in again');
    }

    return this.issue(session.userId, { ...ctx, deviceId: session.deviceId }, { familyId: session.familyId });
  }

  async revokeSession(sessionId: string, reason: string): Promise<void> {
    await this.sessions.update(
      { revokedAt: new Date(), revokedReason: reason },
      { where: { id: sessionId, revokedAt: null } },
    );
    await this.denylist([sessionId]);
  }

  async revokeByRefreshToken(refreshToken: string, reason: string): Promise<void> {
    const session = await this.sessions.findOne({
      attributes: ['id'],
      where: { refreshTokenHash: this.crypto.sha256(refreshToken) },
    });
    if (session) await this.revokeSession(session.id, reason);
  }

  async revokeDevice(userId: string, deviceId: string, reason: string): Promise<void> {
    await this.revokeWhere({ userId, deviceId }, reason);
  }

  /** Signs the user out everywhere (ban, suspension, account deletion). */
  async revokeAll(userId: string, reason: string): Promise<void> {
    await this.revokeWhere({ userId }, reason);
  }

  async isRevoked(sessionId: string): Promise<boolean> {
    return (await this.redis.exists(REVOKED_KEY(sessionId))) === 1;
  }

  async verifyAccess(token: string): Promise<{ userId: string; sessionId: string }> {
    let claims: AccessClaims;
    try {
      claims = await this.jwt.verifyAsync<AccessClaims>(token, { audience: 'access' });
    } catch {
      throw new AppError('UNAUTHENTICATED', 'Invalid or expired access token');
    }
    if (claims.typ !== 'access') throw new AppError('UNAUTHENTICATED', 'Invalid access token');
    if (await this.isRevoked(claims.sid)) throw new AppError('UNAUTHENTICATED', 'Session ended');
    return { userId: claims.sub, sessionId: claims.sid };
  }

  signSignupToken(claims: Omit<SignupClaims, 'typ'>): string {
    return this.jwt.sign(
      { ...claims, typ: 'signup' },
      { audience: 'signup', expiresIn: this.config.get('SIGNUP_TOKEN_TTL_SECONDS') },
    );
  }

  async verifySignupToken(token: string): Promise<SignupClaims> {
    try {
      const claims = await this.jwt.verifyAsync<SignupClaims>(token, { audience: 'signup' });
      if (claims.typ !== 'signup') throw new Error('wrong type');
      return claims;
    } catch {
      throw new AppError('INVALID_TOKEN', 'Sign-up link expired, verify again');
    }
  }

  private async revokeWhere(where: { userId: string; deviceId?: string }, reason: string): Promise<void> {
    const live = await this.sessions.findAll({
      attributes: ['id'],
      where: { ...where, revokedAt: null, expiresAt: { [Op.gt]: new Date() } },
      raw: true,
    });
    await this.sessions.update(
      { revokedAt: new Date(), revokedReason: reason },
      { where: { ...where, revokedAt: null } },
    );
    await this.denylist(live.map((s) => s.id));
  }

  private async denylist(sessionIds: string[]): Promise<void> {
    if (sessionIds.length === 0) return;
    const ttl = this.config.get('JWT_ACCESS_TTL_SECONDS');
    const pipeline = this.redis.pipeline();
    for (const sid of sessionIds) pipeline.set(REVOKED_KEY(sid), '1', 'EX', ttl);
    await pipeline.exec();
  }

  private pair(userId: string, sessionId: string, refreshToken: string, expiresAt: Date): TokenPair {
    const ttl = this.config.get('JWT_ACCESS_TTL_SECONDS');
    const claims: AccessClaims = { sub: userId, sid: sessionId, typ: 'access' };
    return {
      accessToken: this.jwt.sign(claims, { audience: 'access', expiresIn: ttl }),
      accessTokenExpiresIn: ttl,
      refreshToken,
      refreshTokenExpiresAt: expiresAt.toISOString(),
    };
  }
}
