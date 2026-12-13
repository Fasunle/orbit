import { CryptoService } from '../src/common/crypto/crypto.service';
import { AppConfig } from '../src/config/app-config';
import { parseEnv } from '../src/config/env.schema';
import {
  AppSetting,
  CoinTransaction,
  Interest,
  Photo,
  ProfileSensitive,
  User,
  Wallet,
} from '../src/database/models';
import { DEMO_PHONE_PREFIX, seedDatabase } from '../src/database/seed/seed';
import { DEMO_USERS, INTERESTS, PRODUCTS } from '../src/database/seed/seed-data';
import { createTestApp, type TestApp } from './support/test-app';

describe('database seed', () => {
  let t: TestApp;
  const env = parseEnv(process.env);

  beforeAll(async () => {
    t = await createTestApp();
  });
  beforeEach(() => t.reset());
  afterAll(() => t.close());

  it('creates catalogue data and fully set-up demo users', async () => {
    const result = await seedDatabase(t.sequelize, env);
    expect(result).toEqual({
      interests: INTERESTS.length,
      products: PRODUCTS.length,
      settings: expect.any(Number),
      demoUsersCreated: DEMO_USERS.length,
      demoUsersTotal: DEMO_USERS.length,
    });
    expect(await Interest.count()).toBe(INTERESTS.length);
    expect(await AppSetting.count()).toBe(result.settings);

    const demo = (await User.findOne({ where: { phone: `${DEMO_PHONE_PREFIX}0001` } }))!;
    expect(demo.status).toBe('active');
    expect(await Photo.count({ where: { userId: demo.id, status: 'approved' } })).toBe(3);

    const wallet = (await Wallet.findByPk(demo.id))!;
    const ledger = await CoinTransaction.findAll({ where: { userId: demo.id } });
    expect(ledger).toHaveLength(1);
    expect(wallet.sellableBalance).toBe(ledger[0].balanceAfter);

    // Sensitive fields are stored encrypted and readable with the app's key.
    const crypto = t.app.get(CryptoService);
    const sensitive = (await ProfileSensitive.findByPk(demo.id))!;
    expect(sensitive.religionEnc).not.toContain('christianity');
    expect(crypto.decrypt(sensitive.religionEnc!)).toBe('christianity');
    expect(t.app.get(AppConfig).get('NODE_ENV')).toBe('test');
  });

  it('is idempotent and never overwrites admin-changed settings', async () => {
    await seedDatabase(t.sequelize, env);
    await AppSetting.update({ value: 4 }, { where: { key: 'photos.max' } });

    const again = await seedDatabase(t.sequelize, env);
    expect(again.demoUsersCreated).toBe(0);
    expect(again.demoUsersTotal).toBe(DEMO_USERS.length);
    expect(await Interest.count()).toBe(INTERESTS.length);
    expect((await AppSetting.findByPk('photos.max'))?.value).toBe(4);
  });

  it('refuses to run in production', async () => {
    await expect(seedDatabase(t.sequelize, { ...env, NODE_ENV: 'production' })).rejects.toThrow(/production/);
  });
});
