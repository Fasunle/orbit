import { Op } from 'sequelize';

import { CryptoService } from '../../common/crypto/crypto.service';
import type { AppConfig } from '../../config/app-config';
import type { Env } from '../../config/env.schema';
import { SETTINGS } from '../../modules/settings/settings.registry';
import {
  AppSetting,
  CoinTransaction,
  Interest,
  Location,
  Photo,
  Preference,
  Product,
  Profile,
  ProfileSensitive,
  User,
  UserInterest,
  Verification,
  Wallet,
} from '../models';
import { DEMO_USERS, INTERESTS, PRODUCTS } from '../seed/seed-data';
import { cliSequelize } from './cli-env';

/**
 * Idempotent seed: safe to run repeatedly. Upserts catalogue data and creates demo users
 * (phones +2348000000001..030) that are already active and verified around Lagos.
 */
async function main(): Promise<void> {
  const { env, sequelize } = cliSequelize();
  if (env.NODE_ENV === 'production') throw new Error('Refusing to seed demo data in production');
  const crypto = new CryptoService({ get: (k: keyof Env) => env[k] } as AppConfig);

  try {
    await sequelize.transaction(async (transaction) => {
      for (const [i, interest] of INTERESTS.entries()) {
        await Interest.upsert(
          { ...interest, sortOrder: i, active: true },
          { transaction, conflictFields: ['slug'] },
        );
      }
      for (const product of PRODUCTS) {
        await Product.upsert(
          { periodMonths: null, ...product, active: true },
          { transaction, conflictFields: ['sku'] },
        );
      }
      for (const [key, def] of Object.entries(SETTINGS)) {
        // Don't overwrite values an admin has already changed.
        await AppSetting.findOrCreate({
          where: { key },
          defaults: { key, value: def.default, description: def.description },
          transaction,
        });
      }
    });

    const interestIds = new Map(
      (await Interest.findAll({ attributes: ['id', 'slug'], raw: true })).map((i) => [i.slug, i.id]),
    );
    const starter = SETTINGS['coins.starter'].default;
    let created = 0;

    for (const [index, demo] of DEMO_USERS.entries()) {
      const phone = `+234800000${String(index + 1).padStart(4, '0')}`;
      if (await User.findOne({ where: { phone }, attributes: ['id'] })) continue;

      await sequelize.transaction(async (transaction) => {
        const now = new Date();
        const dob = new Date(Date.UTC(now.getUTCFullYear() - demo.age, (index * 5) % 12, 1 + (index % 27)));
        const user = await User.create(
          {
            phone,
            phoneVerifiedAt: now,
            status: 'active',
            dateOfBirth: dob.toISOString().slice(0, 10),
            termsVersion: env.CURRENT_TERMS_VERSION,
            termsAcceptedAt: now,
            privacyVersion: env.CURRENT_PRIVACY_VERSION,
            privacyAcceptedAt: now,
            referralCode: `DEMO${String(index + 1).padStart(4, '0')}`,
            verifiedAt: now,
            lastActiveAt: new Date(now.getTime() - index * 7 * 60_000),
          },
          { transaction },
        );
        const userId = user.id;
        const showReligion = index % 3 === 0;
        const religion = index % 2 === 0 ? 'christianity' : 'islam';

        await Profile.create(
          {
            userId,
            firstName: demo.name,
            sex: demo.sex,
            seeking: [demo.sex === 'male' ? 'female' : 'male'],
            intent: (['dating', 'friendship', 'both'] as const)[index % 3],
            bio: demo.bio,
            city: 'Lagos',
            completeness: 90,
          },
          { transaction },
        );
        await ProfileSensitive.create(
          {
            userId,
            religionEnc: crypto.encrypt(religion),
            religionBidx: crypto.blindIndex('religion', religion),
            showReligion,
            nationalityEnc: crypto.encrypt('NG'),
            nationalityBidx: crypto.blindIndex('nationality', 'NG'),
            showNationality: index % 2 === 0,
          },
          { transaction },
        );
        await Preference.create(
          {
            userId,
            sexes: [demo.sex === 'male' ? 'female' : 'male'],
            ageMin: 21,
            ageMax: 40,
            maxDistanceKm: 50,
          },
          { transaction },
        );
        // Rounded to 2 decimals (~1 km), as the location check stores it.
        await Location.create(
          {
            userId,
            point: { type: 'Point', coordinates: [round2(demo.lng), round2(demo.lat)] },
            accuracyM: 30,
            country: 'NG',
            ipCountry: 'NG',
            city: 'Lagos',
            verifiedAt: now,
          },
          { transaction },
        );
        await UserInterest.bulkCreate(
          demo.interests.flatMap((slug) =>
            interestIds.has(slug) ? [{ userId, interestId: interestIds.get(slug)! }] : [],
          ),
          { transaction },
        );
        await Photo.bulkCreate(
          [0, 1, 2].map((position) => ({
            userId,
            kind: 'profile' as const,
            status: 'approved' as const,
            position,
            originalKey: `seed/${demo.name.toLowerCase()}/${position}.jpg`,
            resizedKey: `seed/${demo.name.toLowerCase()}/${position}_1080.jpg`,
            thumbKey: `seed/${demo.name.toLowerCase()}/${position}_thumb.jpg`,
            mimeType: 'image/jpeg',
            uploadedAt: now,
            hasFace: true,
          })),
          { transaction },
        );
        await Verification.bulkCreate(
          [
            {
              userId,
              type: 'selfie' as const,
              result: 'passed' as const,
              scores: { liveness: 99, faceMatch: 98 },
            },
            { userId, type: 'location' as const, result: 'passed' as const, scores: { accuracyM: 30 } },
          ],
          { transaction },
        );
        await Wallet.create({ userId, sellableBalance: starter }, { transaction });
        await CoinTransaction.create(
          {
            userId,
            amount: starter,
            bucket: 'sellable',
            reason: 'starter',
            reference: null,
            idempotencyKey: `starter:${userId}`,
            balanceAfter: starter,
          },
          { transaction },
        );
      });
      created++;
    }

    const total = await User.count({ where: { phone: { [Op.like]: '+234800000%' } } });
    console.log(
      `Seeded ${INTERESTS.length} interests, ${PRODUCTS.length} products, settings; demo users: ${created} new, ${total} total`,
    );
  } finally {
    await sequelize.close();
  }
}

function round2(n: number): number {
  return Math.round(n * 100) / 100;
}

main().catch((err: unknown) => {
  console.error(err);
  process.exit(1);
});
