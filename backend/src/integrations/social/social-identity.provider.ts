import { Injectable } from '@nestjs/common';
import { OAuth2Client } from 'google-auth-library';
import { createRemoteJWKSet, jwtVerify } from 'jose';

import { AppError } from '../../common/errors/app-error';
import { AppConfig } from '../../config/app-config';

export type SocialProviderName = 'google' | 'apple';

export interface SocialIdentity {
  provider: SocialProviderName;
  /** Stable subject id from the provider. */
  sub: string;
  email: string | null;
  emailVerified: boolean;
}

/** Verifies Google / Apple ID tokens server side. Chosen by `SOCIAL_AUTH_PROVIDER`. */
export abstract class SocialIdentityProvider {
  abstract verify(provider: SocialProviderName, idToken: string): Promise<SocialIdentity>;
}

/** Accepts `fake:<sub>[:<email>]` tokens for local dev and tests. */
@Injectable()
export class FakeSocialIdentityProvider extends SocialIdentityProvider {
  verify(provider: SocialProviderName, idToken: string): Promise<SocialIdentity> {
    const [prefix, sub, email] = idToken.split(':');
    if (prefix !== 'fake' || !sub) return Promise.reject(new AppError('INVALID_TOKEN', 'Invalid ID token'));
    return Promise.resolve({ provider, sub, email: email ?? null, emailVerified: Boolean(email) });
  }
}

const APPLE_ISSUER = 'https://appleid.apple.com';

@Injectable()
export class RealSocialIdentityProvider extends SocialIdentityProvider {
  private readonly google = new OAuth2Client();
  private readonly appleKeys = createRemoteJWKSet(new URL(`${APPLE_ISSUER}/auth/keys`));

  constructor(private readonly config: AppConfig) {
    super();
  }

  async verify(provider: SocialProviderName, idToken: string): Promise<SocialIdentity> {
    try {
      return provider === 'google' ? await this.verifyGoogle(idToken) : await this.verifyApple(idToken);
    } catch (err) {
      if (err instanceof AppError) throw err;
      throw new AppError('INVALID_TOKEN', 'Invalid ID token');
    }
  }

  private async verifyGoogle(idToken: string): Promise<SocialIdentity> {
    const audience = this.config.get('GOOGLE_CLIENT_IDS');
    if (audience.length === 0) throw new AppError('PROVIDER_ERROR', 'Google sign-in is not configured');
    const ticket = await this.google.verifyIdToken({ idToken, audience });
    const payload = ticket.getPayload();
    if (!payload?.sub) throw new AppError('INVALID_TOKEN', 'Invalid ID token');
    return {
      provider: 'google',
      sub: payload.sub,
      email: payload.email ?? null,
      emailVerified: payload.email_verified === true,
    };
  }

  private async verifyApple(idToken: string): Promise<SocialIdentity> {
    const audience = this.config.get('APPLE_CLIENT_IDS');
    if (audience.length === 0) throw new AppError('PROVIDER_ERROR', 'Apple sign-in is not configured');
    const { payload } = await jwtVerify(idToken, this.appleKeys, { issuer: APPLE_ISSUER, audience });
    if (!payload.sub) throw new AppError('INVALID_TOKEN', 'Invalid ID token');
    const email = typeof payload.email === 'string' ? payload.email : null;
    // Apple sends email_verified as a boolean or the string "true".
    const verified = payload.email_verified === true || payload.email_verified === 'true';
    return { provider: 'apple', sub: payload.sub, email, emailVerified: verified };
  }
}
