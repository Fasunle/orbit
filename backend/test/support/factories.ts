import { randomUUID } from 'node:crypto';

import type { TestApp } from './test-app';

let phoneSeq = 0;

/** A unique valid Nigerian mobile number per call. */
export function nextPhone(): string {
  phoneSeq += 1;
  return `+234803${String(1_000_000 + phoneSeq).slice(-7)}`;
}

export function adultDob(age = 25): string {
  const d = new Date();
  d.setUTCFullYear(d.getUTCFullYear() - age);
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toISOString().slice(0, 10);
}

export interface SignedInUser {
  userId: string;
  phone: string;
  deviceId: string;
  accessToken: string;
  refreshToken: string;
  auth: { Authorization: string };
}

/** Reads the code the fake SMS provider "sent" to `phone`. */
export function lastOtp(t: TestApp, phone: string): string {
  const text = t.sms.outbox.get(phone);
  const code = text?.match(/\b(\d{6})\b/)?.[1];
  if (!code) throw new Error(`No OTP sent to ${phone}`);
  return code;
}

/** Full phone sign-up through the public API: OTP request → verify → signup. */
export async function signUpWithPhone(
  t: TestApp,
  opts: { phone?: string; dateOfBirth?: string; referralCode?: string } = {},
): Promise<SignedInUser> {
  const phone = opts.phone ?? nextPhone();
  const deviceId = `device-${randomUUID()}`;
  await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
  const verify = await t.http
    .post('/v1/auth/otp/verify')
    .send({ phone, code: lastOtp(t, phone), deviceId })
    .expect(200);
  const body = verify.body as { signupToken: string; termsVersion: string; privacyVersion: string };

  const signup = await t.http
    .post('/v1/auth/signup')
    .send({
      signupToken: body.signupToken,
      deviceId,
      dateOfBirth: opts.dateOfBirth ?? adultDob(),
      termsVersion: body.termsVersion,
      privacyVersion: body.privacyVersion,
      ...(opts.referralCode && { referralCode: opts.referralCode }),
    })
    .expect(201);
  const result = signup.body as {
    user: { id: string };
    session: { accessToken: string; refreshToken: string };
  };
  return {
    userId: result.user.id,
    phone,
    deviceId,
    accessToken: result.session.accessToken,
    refreshToken: result.session.refreshToken,
    auth: { Authorization: `Bearer ${result.session.accessToken}` },
  };
}
