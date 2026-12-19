import { Body, Controller, HttpCode, HttpStatus, Post, Req } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import type { Request } from 'express';

import { type AuthUser, CurrentUser, Public } from '../../common/auth/auth.decorators';
import { requestMeta } from '../../common/http/request-context';
import { RequestTimeZone } from '../../common/time/time-zone.http';
import { ApiErrors, AUTHED } from '../../docs/error-response';
import {
  AuthResult,
  LogoutDto,
  OtpRequestDto,
  OtpRequestResponse,
  OtpVerifyDto,
  PhoneLinkResponse,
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

  @Public()
  @Post('otp/request')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Send a sign-in code by SMS',
    description:
      '6-digit code, valid 5 minutes. At most 3 requests per phone per 15 minutes, plus a per-IP limit.',
  })
  @ApiOkResponse({ type: OtpRequestResponse })
  @ApiErrors('PHONE_INVALID', 'RATE_LIMITED', 'PROVIDER_ERROR')
  requestOtp(@Body() dto: OtpRequestDto, @Req() req: Request): Promise<OtpRequestResponse> {
    return this.auth.requestOtp(dto.phone, requestMeta(req).ip);
  }

  @Public()
  @Post('otp/verify')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Verify the SMS code',
    description:
      'Existing users get `status: signed_in` with tokens. New phone numbers get `status: signup_required` ' +
      'and a `signupToken` for `POST /v1/auth/signup`. Each code allows 5 attempts.',
  })
  @ApiOkResponse({ type: AuthResult })
  @ApiErrors(
    'PHONE_INVALID',
    'OTP_INVALID',
    'OTP_EXPIRED',
    'OTP_TOO_MANY_ATTEMPTS',
    'ACCOUNT_BANNED',
    'ACCOUNT_SUSPENDED',
  )
  verifyOtp(@Body() dto: OtpVerifyDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.verifyOtp(dto.phone, dto.code, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  @Public()
  @Post('google')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Sign in with Google',
    description: 'Verifies the Google ID token server side. Same result shape as OTP verify.',
  })
  @ApiOkResponse({ type: AuthResult })
  @ApiErrors('INVALID_TOKEN', 'PROVIDER_ERROR', 'ACCOUNT_BANNED', 'ACCOUNT_SUSPENDED')
  google(@Body() dto: SocialSignInDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.socialSignIn('google', dto.idToken, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  @Public()
  @Post('apple')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Sign in with Apple',
    description: 'Verifies the Apple identity token server side. Same result shape as OTP verify.',
  })
  @ApiOkResponse({ type: AuthResult })
  @ApiErrors('INVALID_TOKEN', 'PROVIDER_ERROR', 'ACCOUNT_BANNED', 'ACCOUNT_SUSPENDED')
  apple(@Body() dto: SocialSignInDto, @Req() req: Request): Promise<AuthResult> {
    return this.auth.socialSignIn('apple', dto.idToken, { deviceId: dto.deviceId, ...requestMeta(req) });
  }

  @Public()
  @Post('signup')
  @ApiOperation({
    summary: 'Create the account',
    description:
      'Uses the `signupToken` from OTP or social verification. Records acceptance of the current terms and ' +
      'privacy policy. Under-18s are refused and no account is created. Age is worked out in the zone sent ' +
      'in `X-Time-Zone` (default Africa/Lagos), which becomes the account time zone.',
  })
  @ApiCreatedResponse({ type: AuthResult })
  @ApiErrors('INVALID_TOKEN', 'UNDERAGE', 'TERMS_NOT_ACCEPTED', 'CONFLICT')
  signup(
    @Body() dto: SignupDto,
    @Req() req: Request,
    @RequestTimeZone() timeZone: string | null,
  ): Promise<AuthResult> {
    return this.auth.signup(dto, { deviceId: dto.deviceId, ...requestMeta(req) }, timeZone);
  }

  @Public()
  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Rotate tokens',
    description:
      'Returns a new access and refresh token; the old refresh token stops working. Presenting an already ' +
      'rotated refresh token signs that device out everywhere (`REFRESH_TOKEN_REUSED`).',
  })
  @ApiOkResponse({ type: TokensResponse })
  @ApiErrors('INVALID_TOKEN', 'REFRESH_TOKEN_REUSED')
  refresh(@Body() dto: RefreshDto, @Req() req: Request): Promise<TokensResponse> {
    return this.auth.refresh(dto.refreshToken, requestMeta(req));
  }

  @ApiBearerAuth()
  @Post('logout')
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({
    summary: 'Sign out this session',
    description: 'The access token stops working immediately.',
  })
  @ApiNoContentResponse({ description: 'Signed out' })
  @ApiErrors(...AUTHED)
  async logout(@CurrentUser() user: AuthUser, @Body() dto: LogoutDto): Promise<void> {
    await this.auth.logout(user.sessionId, dto.refreshToken);
  }
}

@ApiTags('auth')
@ApiBearerAuth()
@Controller({ path: 'me/phone', version: '1' })
export class PhoneLinkController {
  constructor(private readonly auth: AuthService) {}

  @Post('otp/request')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Send a code to link a phone number',
    description: 'For accounts created with Google or Apple. A verified phone is required before going live.',
  })
  @ApiOkResponse({ type: OtpRequestResponse })
  @ApiErrors(...AUTHED, 'PHONE_INVALID', 'RATE_LIMITED', 'PROVIDER_ERROR')
  request(@Body() dto: OtpRequestDto, @Req() req: Request): Promise<OtpRequestResponse> {
    return this.auth.requestPhoneLink(dto.phone, requestMeta(req).ip);
  }

  @Post('otp/verify')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Verify the code and link the phone number' })
  @ApiOkResponse({ type: PhoneLinkResponse })
  @ApiErrors(...AUTHED, 'PHONE_INVALID', 'OTP_INVALID', 'OTP_EXPIRED', 'OTP_TOO_MANY_ATTEMPTS', 'PHONE_TAKEN')
  verify(@CurrentUser() user: AuthUser, @Body() dto: PhoneVerifyDto): Promise<PhoneLinkResponse> {
    return this.auth.verifyPhoneLink(user.id, dto.phone, dto.code);
  }
}
