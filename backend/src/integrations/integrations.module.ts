import { Global, Module, type Provider, type Type } from '@nestjs/common';

import { AppConfig } from '../config/app-config';
import type { Env } from '../config/env.schema';
import { FakeFaceProvider, FaceProvider } from './face/face.provider';
import { FakeGeocoderProvider, FakeGeoIpProvider, GeocoderProvider, GeoIpProvider } from './geo/geo.provider';
import { FakePaystackProvider, PaystackProvider } from './paystack/paystack.provider';
import { FakePushProvider, PushProvider } from './push/push.provider';
import {
  FakeSocialIdentityProvider,
  RealSocialIdentityProvider,
  SocialIdentityProvider,
} from './social/social-identity.provider';
import { FakeSmsProvider, SmsProvider, TermiiSmsProvider } from './sms/sms.provider';
import { CloudinaryMediaProvider, FakeMediaProvider, MediaProvider } from './media/media.provider';

type EnvKey = { [K in keyof Env]-?: Env[K] extends string ? K : never }[keyof Env];

/**
 * Binds an abstract integration token to the implementation named by an env var.
 * Implementations that don't exist yet fail fast at boot instead of at first use.
 */
function select<T>(
  token: abstract new (...args: never[]) => T,
  envKey: EnvKey,
  impls: Record<string, Type<T>>,
): Provider[] {
  const classes = Object.values(impls);
  return [
    ...classes,
    {
      provide: token,
      inject: [AppConfig, ...classes],
      useFactory: (config: AppConfig, ...instances: T[]) => {
        const name = config.get(envKey);
        const index = Object.keys(impls).indexOf(name);
        if (index < 0) {
          throw new Error(
            `${envKey}=${name} has no implementation yet (available: ${Object.keys(impls).join(', ')})`,
          );
        }
        return instances[index];
      },
    },
  ];
}

const providers: Provider[] = [
  ...select(SmsProvider, 'SMS_PROVIDER', { fake: FakeSmsProvider, termii: TermiiSmsProvider }),
  ...select(SocialIdentityProvider, 'SOCIAL_AUTH_PROVIDER', {
    fake: FakeSocialIdentityProvider,
    real: RealSocialIdentityProvider,
  }),
  ...select(MediaProvider, 'MEDIA_PROVIDER', {
    fake: FakeMediaProvider,
    cloudinary: CloudinaryMediaProvider,
  }),
  // Real Rekognition, FCM, Paystack and MaxMind adapters land with milestones 3, 4 and 6.
  ...select(FaceProvider, 'FACE_PROVIDER', { fake: FakeFaceProvider }),
  ...select(PushProvider, 'PUSH_PROVIDER', { fake: FakePushProvider }),
  ...select(PaystackProvider, 'PAYSTACK_PROVIDER', { fake: FakePaystackProvider }),
  ...select(GeoIpProvider, 'GEOIP_PROVIDER', { fake: FakeGeoIpProvider }),
  ...select(GeocoderProvider, 'GEOCODER_PROVIDER', { fake: FakeGeocoderProvider }),
];

@Global()
@Module({
  providers,
  exports: [
    SmsProvider,
    SocialIdentityProvider,
    MediaProvider,
    FaceProvider,
    PushProvider,
    PaystackProvider,
    GeoIpProvider,
    GeocoderProvider,
  ],
})
export class IntegrationsModule {}
