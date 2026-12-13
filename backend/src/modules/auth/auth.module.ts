import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';

import { AppConfig } from '../../config/app-config';
import { UsersModule } from '../users/users.module';
import { AuthController, PhoneLinkController } from './auth.controller';
import { AuthService } from './auth.service';
import { JwtAuthGuard } from './jwt-auth.guard';
import { OtpService } from './otp.service';
import { TokenService } from './token.service';

@Module({
  imports: [
    UsersModule,
    JwtModule.registerAsync({
      inject: [AppConfig],
      useFactory: (config: AppConfig) => ({
        secret: config.get('JWT_ACCESS_SECRET'),
        signOptions: { issuer: 'orbit', algorithm: 'HS256' },
        verifyOptions: { issuer: 'orbit', algorithms: ['HS256'] },
      }),
    }),
  ],
  controllers: [AuthController, PhoneLinkController],
  providers: [AuthService, OtpService, TokenService, { provide: APP_GUARD, useClass: JwtAuthGuard }],
  exports: [TokenService],
})
export class AuthModule {}
