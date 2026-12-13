import { Controller, Get, HttpStatus, Inject, Module, Res, VERSION_NEUTRAL } from '@nestjs/common';
import { InjectConnection } from '@nestjs/sequelize';
import {
  ApiOkResponse,
  ApiOperation,
  ApiProperty,
  ApiServiceUnavailableResponse,
  ApiTags,
} from '@nestjs/swagger';
import type { Response } from 'express';
import type { Redis } from 'ioredis';
import type { Sequelize } from 'sequelize-typescript';

import { Public } from '../../common/auth/auth.decorators';
import { REDIS } from '../../redis/redis.constants';

export class DependencyCheck {
  @ApiProperty({ enum: ['up', 'down'] })
  status!: 'up' | 'down';
  latencyMs!: number;
  error?: string;
}

export class HealthChecks {
  database!: DependencyCheck;
  redis!: DependencyCheck;
}

export class HealthResponse {
  @ApiProperty({ enum: ['ok', 'degraded'] })
  status!: 'ok' | 'degraded';
  checks!: HealthChecks;
  uptimeSeconds!: number;
}

/** Runs `fn` with a deadline; never throws. */
export async function check(fn: () => Promise<unknown>, timeoutMs = 2000): Promise<DependencyCheck> {
  const started = Date.now();
  let timer: NodeJS.Timeout | undefined;
  try {
    await Promise.race([
      fn(),
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error('timeout')), timeoutMs);
      }),
    ]);
    return { status: 'up', latencyMs: Date.now() - started };
  } catch (err) {
    return { status: 'down', latencyMs: Date.now() - started, error: (err as Error).message };
  } finally {
    clearTimeout(timer);
  }
}

@ApiTags('health')
@Controller({ path: 'health', version: VERSION_NEUTRAL })
export class HealthController {
  constructor(
    @InjectConnection() private readonly sequelize: Sequelize,
    @Inject(REDIS) private readonly redis: Redis,
  ) {}

  @Public()
  @Get()
  @ApiOperation({
    summary: 'Health check',
    description: 'For the load balancer. Unversioned: `GET /health`.',
  })
  @ApiOkResponse({ type: HealthResponse, description: 'Postgres and Redis are reachable' })
  @ApiServiceUnavailableResponse({ type: HealthResponse, description: 'A dependency is down' })
  async health(@Res({ passthrough: true }) res: Response): Promise<HealthResponse> {
    const [database, redis] = await Promise.all([
      check(() => this.sequelize.query('SELECT 1')),
      check(() => this.redis.ping()),
    ]);
    const ok = database.status === 'up' && redis.status === 'up';
    res.status(ok ? HttpStatus.OK : HttpStatus.SERVICE_UNAVAILABLE);
    return {
      status: ok ? 'ok' : 'degraded',
      checks: { database, redis },
      uptimeSeconds: Math.round(process.uptime()),
    };
  }
}

@Module({ controllers: [HealthController] })
export class HealthModule {}
