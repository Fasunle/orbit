import { Module } from '@nestjs/common';
import { APP_INTERCEPTOR } from '@nestjs/core';

import { TimeZoneSyncInterceptor } from './time-zone-sync.interceptor';
import { UsersService } from './users.service';

@Module({
  providers: [UsersService, { provide: APP_INTERCEPTOR, useClass: TimeZoneSyncInterceptor }],
  exports: [UsersService],
})
export class UsersModule {}
