import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

import type { Env } from './env.schema';

/**
 * Typed, validated view of the environment. Inject this instead of ConfigService
 * so every read is type-checked: `config.get('JWT_ACCESS_TTL_SECONDS')` is a number.
 *
 * Kept separate from AppConfigModule: importing the module validates the environment,
 * importing this class must not (services and tests depend on it).
 */
@Injectable()
export class AppConfig {
  constructor(private readonly config: ConfigService<Env, true>) {}

  get<K extends keyof Env>(key: K): Env[K] {
    return this.config.get(key, { infer: true });
  }

  get isProduction(): boolean {
    return this.get('NODE_ENV') === 'production';
  }

  get isTest(): boolean {
    return this.get('NODE_ENV') === 'test';
  }
}
