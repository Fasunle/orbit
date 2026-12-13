import { Inject, Injectable } from '@nestjs/common';
import type { Redis } from 'ioredis';

import { AppError } from '../common/errors/app-error';
import { REDIS } from './redis.constants';

/** INCR + set expiry on first hit, atomically. Returns [count, ttlMs]. */
const HIT_SCRIPT = `
local count = redis.call('INCR', KEYS[1])
if count == 1 then redis.call('PEXPIRE', KEYS[1], ARGV[1]) end
return { count, redis.call('PTTL', KEYS[1]) }
`;

export interface RateLimitRule {
  /** Logical bucket, e.g. `otp:phone`. */
  name: string;
  limit: number;
  windowSeconds: number;
}

export interface RateLimitResult {
  allowed: boolean;
  remaining: number;
  retryAfterSeconds: number;
}

/** Fixed-window rate limiter in Redis, shared across all API instances. */
@Injectable()
export class RateLimiter {
  constructor(@Inject(REDIS) private readonly redis: Redis) {}

  async hit(rule: RateLimitRule, subject: string): Promise<RateLimitResult> {
    const key = `rl:${rule.name}:${subject}`;
    const [count, ttl] = (await this.redis.eval(HIT_SCRIPT, 1, key, String(rule.windowSeconds * 1000))) as [
      number,
      number,
    ];
    return {
      allowed: count <= rule.limit,
      remaining: Math.max(0, rule.limit - count),
      retryAfterSeconds: Math.max(1, Math.ceil(ttl / 1000)),
    };
  }

  /** Throws `RATE_LIMITED` when the subject is over the limit. */
  async consume(rule: RateLimitRule, subject: string): Promise<void> {
    const result = await this.hit(rule, subject);
    if (!result.allowed) {
      throw new AppError('RATE_LIMITED', 'Too many requests, try again later', {
        retryAfterSeconds: result.retryAfterSeconds,
      });
    }
  }
}
