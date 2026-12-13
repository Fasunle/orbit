import { randomUUID } from 'node:crypto';

import { OtpCode, Referral, Session, User } from '../src/database/models';
import { adultDob, lastOtp, nextPhone, signUpWithPhone } from './support/factories';
import { createTestApp, type TestApp } from './support/test-app';

describe('auth', () => {
  let t: TestApp;

  beforeAll(async () => {
    t = await createTestApp();
  });
  beforeEach(() => t.reset());
  afterAll(() => t.close());

  const device = () => `device-${randomUUID()}`;

  describe('phone OTP', () => {
    it('normalises local numbers, stores only a hash and sends the code', async () => {
      const res = await t.http.post('/v1/auth/otp/request').send({ phone: '0803 555 0101' }).expect(200);
      expect(res.body).toEqual({ expiresInSeconds: 300 });

      const code = lastOtp(t, '+2348035550101');
      const row = await OtpCode.findOne({ where: { phone: '+2348035550101' } });
      expect(row?.codeHash).toMatch(/^[0-9a-f]{64}$/);
      expect(row?.codeHash).not.toContain(code);
    });

    it('rejects invalid numbers', async () => {
      const res = await t.http.post('/v1/auth/otp/request').send({ phone: '12345' }).expect(400);
      expect(res.body.error.code).toBe('PHONE_INVALID');
    });

    it('limits requests to 3 per phone per window', async () => {
      const phone = nextPhone();
      for (let i = 0; i < 3; i++) await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      const res = await t.http.post('/v1/auth/otp/request').send({ phone }).expect(429);
      expect(res.body.error).toMatchObject({
        code: 'RATE_LIMITED',
        details: { retryAfterSeconds: expect.any(Number) },
      });
    });

    it('supersedes the previous code when a new one is requested', async () => {
      const phone = nextPhone();
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      const first = lastOtp(t, phone);
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      const second = lastOtp(t, phone);
      if (first !== second) {
        const res = await t.http.post('/v1/auth/otp/verify').send({ phone, code: first, deviceId: device() });
        expect(res.status).toBe(400);
      }
      await t.http.post('/v1/auth/otp/verify').send({ phone, code: second, deviceId: device() }).expect(200);
    });

    it('counts wrong attempts and locks the code after 5', async () => {
      const phone = nextPhone();
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      const right = lastOtp(t, phone);
      const wrong = right === '000000' ? '111111' : '000000';

      const first = await t.http.post('/v1/auth/otp/verify').send({ phone, code: wrong, deviceId: device() });
      expect(first.body.error).toMatchObject({ code: 'OTP_INVALID', details: { attemptsLeft: 4 } });
      for (let i = 0; i < 4; i++) {
        await t.http.post('/v1/auth/otp/verify').send({ phone, code: wrong, deviceId: device() }).expect(400);
      }
      const locked = await t.http
        .post('/v1/auth/otp/verify')
        .send({ phone, code: right, deviceId: device() });
      expect(locked.status).toBe(429);
      expect(locked.body.error.code).toBe('OTP_TOO_MANY_ATTEMPTS');
    });

    it('rejects a code that was already used', async () => {
      const phone = nextPhone();
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      const code = lastOtp(t, phone);
      await t.http.post('/v1/auth/otp/verify').send({ phone, code, deviceId: device() }).expect(200);
      const again = await t.http
        .post('/v1/auth/otp/verify')
        .send({ phone, code, deviceId: device() })
        .expect(400);
      expect(again.body.error.code).toBe('OTP_EXPIRED');
    });

    it('rejects expired codes', async () => {
      const phone = nextPhone();
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      await OtpCode.update({ expiresAt: new Date(Date.now() - 1000) }, { where: { phone } });
      const res = await t.http
        .post('/v1/auth/otp/verify')
        .send({ phone, code: lastOtp(t, phone), deviceId: device() })
        .expect(400);
      expect(res.body.error.code).toBe('OTP_EXPIRED');
    });

    it('validates the request body with field-level errors', async () => {
      const res = await t.http
        .post('/v1/auth/otp/verify')
        .send({ phone: nextPhone(), code: 'abc', extra: 1 });
      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('VALIDATION_FAILED');
      const fields = (res.body.error.details.fields as Array<{ field: string }>).map((f) => f.field);
      expect(fields).toEqual(expect.arrayContaining(['code', 'deviceId', 'extra']));
    });
  });

  describe('sign-up', () => {
    async function verifiedSignupToken(phone = nextPhone()) {
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      const res = await t.http
        .post('/v1/auth/otp/verify')
        .send({ phone, code: lastOtp(t, phone), deviceId: device() })
        .expect(200);
      expect(res.body).toMatchObject({
        status: 'signup_required',
        termsVersion: '2026-01',
        privacyVersion: '2026-01',
      });
      return res.body.signupToken as string;
    }

    const signup = (signupToken: string, overrides: Record<string, unknown> = {}) =>
      t.http.post('/v1/auth/signup').send({
        signupToken,
        deviceId: device(),
        dateOfBirth: adultDob(),
        termsVersion: '2026-01',
        privacyVersion: '2026-01',
        ...overrides,
      });

    it('creates the account with its profile, preferences, wallet and session', async () => {
      const user = await signUpWithPhone(t);
      const row = (await User.findByPk(user.userId, {
        include: ['profile', 'preference', 'wallet', 'sensitive'],
      }))!.get({ plain: true });
      expect(row).toMatchObject({
        status: 'pending',
        phone: user.phone,
        termsVersion: '2026-01',
        profile: { userId: user.userId },
        sensitive: { showReligion: false, showNationality: false },
        preference: { ageMin: 18, ageMax: 99 },
        wallet: { lockedBalance: 0, sellableBalance: 0 },
      });
      expect(row.referralCode).toMatch(/^[A-Z2-9]{8}$/);
      expect(await Session.count({ where: { userId: user.userId } })).toBe(1);

      await t.http.get('/v1/me/profile').set(user.auth).expect(200);
    });

    it('refuses under-18s and creates nothing', async () => {
      const token = await verifiedSignupToken();
      const res = await signup(token, { dateOfBirth: adultDob(17) }).expect(403);
      expect(res.body.error.code).toBe('UNDERAGE');
      expect(await User.count()).toBe(0);
    });

    it('requires the current terms and privacy versions', async () => {
      const token = await verifiedSignupToken();
      const terms = await signup(token, { termsVersion: '2025-01' }).expect(400);
      expect(terms.body.error).toMatchObject({
        code: 'TERMS_NOT_ACCEPTED',
        details: { termsVersion: '2026-01' },
      });
      const privacy = await signup(token, { privacyVersion: 'old' }).expect(400);
      expect(privacy.body.error.details).toEqual({ privacyVersion: '2026-01' });
    });

    it('rejects invalid sign-up tokens', async () => {
      const res = await signup('not-a-token').expect(401);
      expect(res.body.error.code).toBe('INVALID_TOKEN');
    });

    it('treats a replayed sign-up token as sign-in instead of creating a duplicate', async () => {
      const token = await verifiedSignupToken();
      const first = await signup(token).expect(201);
      const second = await signup(token).expect(201);
      expect(second.body.user.id).toBe(first.body.user.id);
      expect(second.body.user.isNewUser).toBe(false);
      expect(await User.count()).toBe(1);
    });

    it('records a referral when a valid invite code is given, ignoring unknown codes', async () => {
      const inviter = await signUpWithPhone(t);
      const { referralCode } = (await User.findByPk(inviter.userId))!;
      const invitee = await signUpWithPhone(t, { referralCode: referralCode.toLowerCase() });
      const referral = await Referral.findOne({ where: { inviteeId: invitee.userId }, raw: true });
      expect(referral).toMatchObject({
        inviterId: inviter.userId,
        source: 'code',
        status: 'pending',
        inviteePhoneHash: expect.stringMatching(/^[0-9a-f]{64}$/),
      });

      await signUpWithPhone(t, { referralCode: 'NOPE1234' });
      expect(await Referral.count()).toBe(1);
    });

    it('signs an existing user in on OTP verify', async () => {
      const user = await signUpWithPhone(t);
      await t.http.post('/v1/auth/otp/request').send({ phone: user.phone }).expect(200);
      const res = await t.http
        .post('/v1/auth/otp/verify')
        .send({ phone: user.phone, code: lastOtp(t, user.phone), deviceId: device() })
        .expect(200);
      expect(res.body).toMatchObject({
        status: 'signed_in',
        user: { id: user.userId, status: 'pending', hasPhone: true, isNewUser: false },
        session: {
          accessToken: expect.any(String),
          refreshToken: expect.any(String),
          accessTokenExpiresIn: 900,
        },
      });
    });
  });

  describe('account status on sign-in', () => {
    async function signInAgain(phone: string) {
      await t.http.post('/v1/auth/otp/request').send({ phone }).expect(200);
      return t.http.post('/v1/auth/otp/verify').send({ phone, code: lastOtp(t, phone), deviceId: device() });
    }

    it.each([
      ['banned', 'ACCOUNT_BANNED'],
      ['suspended', 'ACCOUNT_SUSPENDED'],
    ] as const)('blocks %s users', async (status, code) => {
      const user = await signUpWithPhone(t);
      await User.update({ status }, { where: { id: user.userId } });
      const res = await signInAgain(user.phone);
      expect(res.status).toBe(403);
      expect(res.body.error.code).toBe(code);
    });

    it('restores a soft-deleted account within 30 days', async () => {
      const user = await signUpWithPhone(t);
      await User.update({ status: 'deleted', deletedAt: new Date() }, { where: { id: user.userId } });
      const res = await signInAgain(user.phone);
      expect(res.status).toBe(200);
      expect(res.body.user.status).toBe('pending');
      expect((await User.findByPk(user.userId))?.deletedAt).toBeNull();
    });

    it('does not restore accounts deleted more than 30 days ago', async () => {
      const user = await signUpWithPhone(t);
      const longAgo = new Date(Date.now() - 31 * 86_400_000);
      await User.update({ status: 'deleted', deletedAt: longAgo }, { where: { id: user.userId } });
      const res = await signInAgain(user.phone);
      expect(res.status).toBe(404);
    });
  });

  describe('sessions', () => {
    it('requires a bearer token on protected routes', async () => {
      const missing = await t.http.get('/v1/me/profile').expect(401);
      expect(missing.body.error.code).toBe('UNAUTHENTICATED');
      await t.http.get('/v1/me/profile').set('Authorization', 'Bearer nope').expect(401);
      await t.http.get('/v1/me/profile').set('Authorization', 'Basic abc').expect(401);
    });

    it('rotates refresh tokens and detects reuse', async () => {
      const user = await signUpWithPhone(t);
      const rotated = await t.http
        .post('/v1/auth/refresh')
        .send({ refreshToken: user.refreshToken })
        .expect(200);
      expect(rotated.body.refreshToken).not.toBe(user.refreshToken);
      const newAuth = { Authorization: `Bearer ${rotated.body.accessToken as string}` };
      await t.http.get('/v1/me/profile').set(newAuth).expect(200);

      // Replaying the old token revokes the device, including the newest access token.
      const reuse = await t.http
        .post('/v1/auth/refresh')
        .send({ refreshToken: user.refreshToken })
        .expect(401);
      expect(reuse.body.error.code).toBe('REFRESH_TOKEN_REUSED');
      await t.http.get('/v1/me/profile').set(newAuth).expect(401);
      await t.http.post('/v1/auth/refresh').send({ refreshToken: rotated.body.refreshToken }).expect(401);
    });

    it('allows only one of two concurrent refreshes with the same token', async () => {
      const user = await signUpWithPhone(t);
      const results = await Promise.all(
        [1, 2].map(() => t.http.post('/v1/auth/refresh').send({ refreshToken: user.refreshToken })),
      );
      expect(results.map((r) => r.status).sort()).toEqual([200, 401]);
    });

    it('rejects unknown and expired refresh tokens', async () => {
      await t.http.post('/v1/auth/refresh').send({ refreshToken: 'unknown' }).expect(401);
      const user = await signUpWithPhone(t);
      await Session.update({ expiresAt: new Date(Date.now() - 1000) }, { where: { userId: user.userId } });
      const res = await t.http.post('/v1/auth/refresh').send({ refreshToken: user.refreshToken }).expect(401);
      expect(res.body.error.code).toBe('INVALID_TOKEN');
    });

    it('logs out the current session immediately', async () => {
      const user = await signUpWithPhone(t);
      await t.http.post('/v1/auth/logout').set(user.auth).send({}).expect(204);
      await t.http.get('/v1/me/profile').set(user.auth).expect(401);
      await t.http.post('/v1/auth/refresh').send({ refreshToken: user.refreshToken }).expect(401);
    });

    it('logs out by refresh token', async () => {
      const user = await signUpWithPhone(t);
      await t.http
        .post('/v1/auth/logout')
        .set(user.auth)
        .send({ refreshToken: user.refreshToken })
        .expect(204);
      await t.http.post('/v1/auth/refresh').send({ refreshToken: user.refreshToken }).expect(401);
    });
  });

  describe('Google and Apple', () => {
    it.each(['google', 'apple'] as const)('signs up and back in with %s', async (provider) => {
      const idToken = `fake:${provider}-sub-${randomUUID()}:ada@example.com`;
      const first = await t.http
        .post(`/v1/auth/${provider}`)
        .send({ idToken, deviceId: device() })
        .expect(200);
      expect(first.body.status).toBe('signup_required');

      const created = await t.http
        .post('/v1/auth/signup')
        .send({
          signupToken: first.body.signupToken,
          deviceId: device(),
          dateOfBirth: adultDob(),
          termsVersion: '2026-01',
          privacyVersion: '2026-01',
        })
        .expect(201);
      expect(created.body.user).toMatchObject({ hasPhone: false, isNewUser: true });
      const user = await User.findByPk(created.body.user.id as string);
      expect(user?.email).toBe('ada@example.com');
      expect(provider === 'google' ? user?.googleSub : user?.appleSub).toMatch(
        new RegExp(`^${provider}-sub-`),
      );

      const again = await t.http
        .post(`/v1/auth/${provider}`)
        .send({ idToken, deviceId: device() })
        .expect(200);
      expect(again.body).toMatchObject({ status: 'signed_in', user: { id: created.body.user.id } });
    });

    it('rejects invalid ID tokens', async () => {
      const res = await t.http
        .post('/v1/auth/google')
        .send({ idToken: 'garbage', deviceId: device() })
        .expect(401);
      expect(res.body.error.code).toBe('INVALID_TOKEN');
    });

    it('links a verified phone to a social account and refuses numbers owned by others', async () => {
      const idToken = `fake:google-sub-${randomUUID()}`;
      const start = await t.http.post('/v1/auth/google').send({ idToken, deviceId: device() });
      const created = await t.http.post('/v1/auth/signup').send({
        signupToken: start.body.signupToken,
        deviceId: device(),
        dateOfBirth: adultDob(),
        termsVersion: '2026-01',
        privacyVersion: '2026-01',
      });
      const auth = { Authorization: `Bearer ${created.body.session.accessToken as string}` };

      const phone = nextPhone();
      await t.http.post('/v1/me/phone/otp/request').set(auth).send({ phone }).expect(200);
      const linked = await t.http
        .post('/v1/me/phone/otp/verify')
        .set(auth)
        .send({ phone, code: lastOtp(t, phone) })
        .expect(200);
      expect(linked.body).toEqual({ phone });

      const other = await signUpWithPhone(t);
      await t.http.post('/v1/me/phone/otp/request').set(auth).send({ phone: other.phone }).expect(200);
      const taken = await t.http
        .post('/v1/me/phone/otp/verify')
        .set(auth)
        .send({ phone: other.phone, code: lastOtp(t, other.phone) })
        .expect(409);
      expect(taken.body.error.code).toBe('PHONE_TAKEN');
    });
  });
});
