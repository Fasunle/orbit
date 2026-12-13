import { Interest, ProfileSensitive } from '../src/database/models';
import { type SignedInUser, signUpWithPhone } from './support/factories';
import { createTestApp, type TestApp } from './support/test-app';

describe('profile, interests and preferences', () => {
  let t: TestApp;
  let user: SignedInUser;
  let interestIds: number[];

  beforeAll(async () => {
    t = await createTestApp();
  });
  beforeEach(async () => {
    await t.reset();
    user = await signUpWithPhone(t, { dateOfBirth: '1998-05-21' });
    const created = await Interest.bulkCreate(
      ['Afrobeats', 'Jollof', 'Football', 'Reading', 'Travel', 'Gaming'].map((name, i) => ({
        slug: name.toLowerCase(),
        name,
        category: i < 3 ? 'Fun' : 'Mind',
        sortOrder: i,
      })),
    );
    await Interest.create({ slug: 'retired', name: 'Retired', category: 'Old', active: false });
    interestIds = created.map((i) => i.id);
  });
  afterAll(() => t.close());

  it('returns a fresh profile with age computed from date of birth', async () => {
    const res = await t.http.get('/v1/me/profile').set(user.auth).expect(200);
    expect(res.body).toMatchObject({
      userId: user.userId,
      status: 'pending',
      verified: false,
      dateOfBirth: '1998-05-21',
      age: expect.any(Number),
      seeking: [],
      religion: null,
      showReligion: false,
      interests: [],
      completeness: 0,
    });
    expect(res.body.age).toBeGreaterThanOrEqual(28);
  });

  it('updates profile fields and recomputes completeness', async () => {
    const res = await t.http
      .patch('/v1/me/profile')
      .set(user.auth)
      .send({
        firstName: '  Ada  ',
        sex: 'female',
        seeking: ['male'],
        intent: 'dating',
        bio: 'Product designer who loves jollof.',
      })
      .expect(200);
    expect(res.body).toMatchObject({ firstName: 'Ada', sex: 'female', seeking: ['male'], intent: 'dating' });
    expect(res.body.completeness).toBe(55);
  });

  it('clears the bio with an empty string', async () => {
    await t.http
      .patch('/v1/me/profile')
      .set(user.auth)
      .send({ bio: 'Something long enough here' })
      .expect(200);
    const res = await t.http.patch('/v1/me/profile').set(user.auth).send({ bio: '' }).expect(200);
    expect(res.body.bio).toBeNull();
  });

  it('encrypts religion and nationality at rest with a blind index', async () => {
    const res = await t.http
      .patch('/v1/me/profile')
      .set(user.auth)
      .send({ religion: 'christianity', nationality: 'ng', showReligion: true })
      .expect(200);
    expect(res.body).toMatchObject({
      religion: 'christianity',
      nationality: 'NG',
      showReligion: true,
      showNationality: false,
    });

    const row = (await ProfileSensitive.findByPk(user.userId))!;
    expect(row.religionEnc).toBeInstanceOf(Buffer);
    expect(row.religionEnc!.toString('utf8')).not.toContain('christianity');
    expect(row.nationalityEnc!.toString('utf8')).not.toContain('NG');
    expect(row.religionBidx).toMatch(/^[0-9a-f]{64}$/);

    const cleared = await t.http.patch('/v1/me/profile').set(user.auth).send({ religion: null }).expect(200);
    expect(cleared.body.religion).toBeNull();
    expect((await ProfileSensitive.findByPk(user.userId))?.religionBidx).toBeNull();
  });

  it('rejects values outside the controlled vocabularies', async () => {
    const res = await t.http
      .patch('/v1/me/profile')
      .set(user.auth)
      .send({ religion: 'jedi', nationality: 'Nigeria', sex: 'other', bio: 'x'.repeat(301) })
      .expect(400);
    const fields = (res.body.error.details.fields as Array<{ field: string }>).map((f) => f.field);
    expect(fields).toEqual(expect.arrayContaining(['religion', 'nationality', 'sex', 'bio']));
  });

  it('refuses to change date of birth', async () => {
    const res = await t.http
      .patch('/v1/me/profile')
      .set(user.auth)
      .send({ dateOfBirth: '1990-01-01' })
      .expect(409);
    expect(res.body.error).toMatchObject({ code: 'IMMUTABLE_FIELD', details: { field: 'dateOfBirth' } });
  });

  describe('interests', () => {
    it('lists only active interests publicly, with a cache header', async () => {
      const res = await t.http.get('/v1/interests').expect(200);
      expect(res.headers['cache-control']).toBe('public, max-age=300');
      expect(res.body).toHaveLength(6);
      expect(res.body.map((i: { slug: string }) => i.slug)).not.toContain('retired');
      expect(res.body[0]).toEqual({
        id: expect.any(Number),
        slug: 'afrobeats',
        name: 'Afrobeats',
        category: 'Fun',
        emoji: null,
      });
    });

    it('replaces my interests and shows them on my profile', async () => {
      await t.http
        .put('/v1/me/interests')
        .set(user.auth)
        .send({ interestIds: interestIds.slice(0, 5) })
        .expect(200);
      const res = await t.http
        .put('/v1/me/interests')
        .set(user.auth)
        .send({ interestIds: interestIds.slice(2, 5) })
        .expect(200);
      expect(res.body.map((i: { name: string }) => i.name).sort()).toEqual(['Football', 'Reading', 'Travel']);

      const profile = await t.http.get('/v1/me/profile').set(user.auth).expect(200);
      expect(profile.body.interests).toHaveLength(3);
      expect(profile.body.completeness).toBe(9);
    });

    it('requires 3 to 10 unique interests', async () => {
      await t.http
        .put('/v1/me/interests')
        .set(user.auth)
        .send({ interestIds: interestIds.slice(0, 2) })
        .expect(400);
      await t.http
        .put('/v1/me/interests')
        .set(user.auth)
        .send({ interestIds: [interestIds[0], interestIds[0], interestIds[1]] })
        .expect(400);
    });

    it('rejects unknown or inactive interests', async () => {
      const retired = (await Interest.findOne({ where: { slug: 'retired' } }))!.id;
      const res = await t.http
        .put('/v1/me/interests')
        .set(user.auth)
        .send({ interestIds: [interestIds[0], interestIds[1], retired, 999_999] })
        .expect(400);
      expect(res.body.error.details.unknownIds).toEqual([retired, 999_999]);
    });
  });

  describe('preferences', () => {
    const prefs = {
      ageMin: 24,
      ageMax: 35,
      maxDistanceKm: 25,
      sexes: ['male'],
      nationalities: ['ng', 'GH'],
      religions: ['christianity'],
    };

    it('starts with defaults and can be replaced', async () => {
      const initial = await t.http.get('/v1/me/preferences').set(user.auth).expect(200);
      expect(initial.body).toEqual({
        ageMin: 18,
        ageMax: 99,
        maxDistanceKm: 50,
        sexes: [],
        nationalities: [],
        religions: [],
      });

      const res = await t.http.put('/v1/me/preferences').set(user.auth).send(prefs).expect(200);
      expect(res.body).toEqual({ ...prefs, nationalities: ['NG', 'GH'] });
      const again = await t.http.get('/v1/me/preferences').set(user.auth).expect(200);
      expect(again.body).toEqual(res.body);
    });

    it('rejects an inverted age range and out-of-range values', async () => {
      const inverted = await t.http
        .put('/v1/me/preferences')
        .set(user.auth)
        .send({ ...prefs, ageMin: 40, ageMax: 30 })
        .expect(400);
      expect(inverted.body.error.details).toEqual({ ageMin: 40, ageMax: 30 });

      await t.http
        .put('/v1/me/preferences')
        .set(user.auth)
        .send({ ...prefs, ageMin: 17 })
        .expect(400);
      await t.http
        .put('/v1/me/preferences')
        .set(user.auth)
        .send({ ...prefs, maxDistanceKm: 0 })
        .expect(400);
    });
  });
});
