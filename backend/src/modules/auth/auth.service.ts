import { Injectable } from '@nestjs/common';

import { AppError } from '../../common/errors/app-error';
import { AppConfig } from '../../config/app-config';
import type { User } from '../../database/models';
import {
  SocialIdentityProvider,
  type SocialProviderName,
} from '../../integrations/social/social-identity.provider';
import { UsersService } from '../users/users.service';
import type { AuthResult, SignupDto } from './auth.dto';
import { OtpService } from './otp.service';
import { normalizePhone } from './phone';
import { type SessionContext, TokenService } from './token.service';

@Injectable()
export class AuthService {
  constructor(
    private readonly otp: OtpService,
    private readonly tokens: TokenService,
    private readonly users: UsersService,
    private readonly social: SocialIdentityProvider,
    private readonly config: AppConfig,
  ) {}

  requestOtp(rawPhone: string, ip: string | null) {
    return this.otp.request(normalizePhone(rawPhone), ip);
  }

  async verifyOtp(rawPhone: string, code: string, ctx: SessionContext): Promise<AuthResult> {
    const phone = normalizePhone(rawPhone);
    await this.otp.verify(phone, code);
    const user = await this.users.findByPhone(phone);
    if (user) return this.signIn(user, ctx, false);
    return this.signupRequired(this.tokens.signSignupToken({ phone }));
  }

  async socialSignIn(
    provider: SocialProviderName,
    idToken: string,
    ctx: SessionContext,
  ): Promise<AuthResult> {
    const identity = await this.social.verify(provider, idToken);
    const user = await this.users.findBySocial(provider, identity.sub);
    if (user) return this.signIn(user, ctx, false);
    // No automatic linking by email: an unverified or recycled email would let someone take over an account.
    return this.signupRequired(
      this.tokens.signSignupToken({
        social: { provider, sub: identity.sub, email: identity.email, emailVerified: identity.emailVerified },
      }),
    );
  }

  async signup(dto: SignupDto, ctx: SessionContext, timeZone: string | null = null): Promise<AuthResult> {
    const claims = await this.tokens.verifySignupToken(dto.signupToken);
    if (dto.termsVersion !== this.config.get('CURRENT_TERMS_VERSION')) {
      throw new AppError('TERMS_NOT_ACCEPTED', 'Accept the current terms to continue', {
        termsVersion: this.config.get('CURRENT_TERMS_VERSION'),
      });
    }
    if (dto.privacyVersion !== this.config.get('CURRENT_PRIVACY_VERSION')) {
      throw new AppError('TERMS_NOT_ACCEPTED', 'Accept the current privacy policy to continue', {
        privacyVersion: this.config.get('CURRENT_PRIVACY_VERSION'),
      });
    }

    // The same signup token may be replayed (double tap); return the existing account instead of failing.
    const existing = claims.phone
      ? await this.users.findByPhone(claims.phone)
      : claims.social
        ? await this.users.findBySocial(claims.social.provider, claims.social.sub)
        : null;
    if (existing) return this.signIn(existing, ctx, false);

    const social = claims.social ? { sub: claims.social.sub, email: claims.social.email } : undefined;
    const user = await this.users.createAccount({
      phone: claims.phone,
      google: claims.social?.provider === 'google' ? social : undefined,
      apple: claims.social?.provider === 'apple' ? social : undefined,
      dateOfBirth: dto.dateOfBirth,
      timeZone,
      termsVersion: dto.termsVersion,
      privacyVersion: dto.privacyVersion,
      referralCode: dto.referralCode,
      deviceId: ctx.deviceId,
    });
    return this.signIn(user, ctx, true);
  }

  refresh(refreshToken: string, ctx: Omit<SessionContext, 'deviceId'>) {
    return this.tokens.rotate(refreshToken, ctx);
  }

  async logout(sessionId: string, refreshToken?: string): Promise<void> {
    if (refreshToken) await this.tokens.revokeByRefreshToken(refreshToken, 'logout');
    else await this.tokens.revokeSession(sessionId, 'logout');
  }

  requestPhoneLink(rawPhone: string, ip: string | null) {
    return this.otp.request(normalizePhone(rawPhone), ip);
  }

  async verifyPhoneLink(userId: string, rawPhone: string, code: string) {
    const phone = normalizePhone(rawPhone);
    await this.otp.verify(phone, code);
    const user = await this.users.attachPhone(userId, phone);
    return { phone: user.phone };
  }

  private async signIn(user: User, ctx: SessionContext, isNewUser: boolean): Promise<AuthResult> {
    const active = await this.users.assertCanSignIn(user);
    const session = await this.tokens.issue(active.id, ctx);
    return {
      status: 'signed_in',
      session,
      user: { id: active.id, status: active.status, hasPhone: Boolean(active.phone), isNewUser },
    };
  }

  private signupRequired(signupToken: string): AuthResult {
    return {
      status: 'signup_required',
      signupToken,
      termsVersion: this.config.get('CURRENT_TERMS_VERSION'),
      privacyVersion: this.config.get('CURRENT_PRIVACY_VERSION'),
    };
  }
}
