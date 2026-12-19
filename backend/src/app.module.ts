import { Module } from '@nestjs/common';
import { APP_FILTER } from '@nestjs/core';

import { CryptoModule } from './common/crypto/crypto.service';
import { AllExceptionsFilter } from './common/errors/all-exceptions.filter';
import { LoggerModule } from './common/logging/logger.module';
import { TimeModule } from './common/time/time.service';
import { AppConfigModule } from './config/app-config.module';
import { DatabaseModule } from './database/database.module';
import { IntegrationsModule } from './integrations/integrations.module';
import { AuthModule } from './modules/auth/auth.module';
import { HealthModule } from './modules/health/health.controller';
import { PhotosModule } from './modules/photos/photos.module';
import { ProfilesModule } from './modules/profiles/profiles.module';
import { SettingsModule } from './modules/settings/settings.service';
import { UsersModule } from './modules/users/users.module';
import { QueueModule } from './queue/queue.module';
import { RedisModule } from './redis/redis.module';

@Module({
  imports: [
    // infrastructure
    AppConfigModule,
    LoggerModule,
    CryptoModule,
    TimeModule,
    DatabaseModule,
    RedisModule,
    QueueModule,
    IntegrationsModule,
    SettingsModule,
    // features
    HealthModule,
    AuthModule,
    UsersModule,
    ProfilesModule,
    PhotosModule,
  ],
  providers: [{ provide: APP_FILTER, useClass: AllExceptionsFilter }],
})
export class AppModule {}
