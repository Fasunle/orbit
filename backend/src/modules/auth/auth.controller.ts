import { Body, Controller, HttpCode, HttpStatus, Post, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { Request } from 'express';

import { type AuthUser, CurrentUser, Public } from '../../common/auth/auth.decorators';
import { requestMeta } from '../../common/http/request-context';
import {
  AuthResult,
  LogoutDto,
  OtpRequestDto,
  OtpRequestResponse,
  OtpVerifyDto,
  PhoneVerifyDto,
  RefreshDto,
  SignupDto,
  SocialSignInDto,
  TokensResponse,
} from './auth.dto';
import { AuthService } from './auth.service';

@ApiTags('auth')
@Controller({ path: 'auth', version: '1' })
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  /** Sends a 6-digit code by SMS. Limited per phone and per IP. */
  @Public()
  @Post('otp/request')
  @HttpCode(HttpStatus.OK)
  requestOtp(@Body() dto: OtpRequestDto, @Req() req: Request): Promise<OtpRequestResponse> {
    return this.auth.requestOtp(dto.phone, requestMeta(req).ip);
  }

  /** Verifies the code. Signs in an existing user or returns a sign-up token for a new one. */
  @Public()
  @Post('otp/verify')
  @HttpCode(HttpStatus.OK)
  verifyOtp(@Body() dto: OtpVerifyDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.verifyOtp(dto.phone, dto.code, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  @Public()
  @Post('google')
  @HttpCode(HttpStatus.OK)
  google(@Body() dto: SocialSignInDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.socialSignIn('google', dto.idToken, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  @Public()
  @Post('apple')
  @HttpCode(HttpStatus.OK)
  apple(@Body() dto: SocialSignInDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.socialSignIn('apple', dto.idToken, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  /** Creates the account after OTP or social verification. Refuses under-18s. */
  @Public()
  @Post('signup')
  signup(@Body() dto: SignupDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.signup(dto, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  /** Rotates the refresh token. Reusing an old one signs that device out. */
  @Public()
  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  refresh(@Body() dto: RefreshDto, @Req() req: Request): Promise<TokensResponse> {
    return this.auth.refresh(dto.refreshToken, requestMeta(req));
  }

  @ApiBearerAuth()
  @Post('logout')
  @HttpCode(HttpStatus.NO_CONTENT)
  async logout(@CurrentUser() user: AuthUser, @Body() dto: LogoutDto): Promise<void> {
    await this.auth.logout(user.sessionId, dto.refreshToken);
  }
}

/** Links a phone number to an account created with Google or Apple. */
@ApiTags('auth')
@ApiBearerAuth()
@Controller({ path: 'me/phone', version: '1' })
export class PhoneLinkController {
  constructor(private readonly auth: AuthService) {}

  @Post('otp/request')
  @HttpCode(HttpStatus.OK)
  request(@Body() dto: OtpRequestDto, @Req() req: Request): Promise<OtpRequestResponse> {
    return this.auth.requestPhoneLink(dto.phone, requestMeta(req).ip);
  }

  @Post('otp/verify')
  @HttpCode(HttpStatus.OK)
  verify(@CurrentUser() user: AuthUser, @Body() dto: PhoneVerifyDto) {
    return this.auth.verifyPhoneLink(user.id, dto.phone, dto.code);
  }
}
