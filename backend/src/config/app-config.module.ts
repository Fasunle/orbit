import { Global, Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';

import { AppConfig } from './app-config';
import { parseEnv } from './env.schema';

/** Loads `.env`, validates it with zod (fails fast at boot) and exposes `AppConfig` globally. */
@Global()
@Module({
  imports: [ConfigModule.forRoot({ isGlobal: true, cache: true, validate: parseEnv })],
  providers: [AppConfig],
  exports: [AppConfig],
})
export class AppConfigModule {}
