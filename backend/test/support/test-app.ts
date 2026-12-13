import 'reflect-metadata';

import type { NestExpressApplication } from '@nestjs/platform-express';
import { getConnectionToken } from '@nestjs/sequelize';
import { Test } from '@nestjs/testing';
import type { Redis } from 'ioredis';
import { QueryTypes } from 'sequelize';
import type { Sequelize } from 'sequelize-typescript';
import request from 'supertest';
import type TestAgent from 'supertest/lib/agent';

import { AppModule } from '../../src/app.module';
import { configureApp } from '../../src/bootstrap';
import { FaceProvider, type FakeFaceProvider } from '../../src/integrations/face/face.provider';
import { type FakeMediaProvider, MediaProvider } from '../../src/integrations/media/media.provider';
import { type FakeSmsProvider, SmsProvider } from '../../src/integrations/sms/sms.provider';
import { SettingsService } from '../../src/modules/settings/settings.service';
import { REDIS } from '../../src/redis/redis.constants';

export interface TestApp {
  app: NestExpressApplication;
  http: TestAgent;
  sequelize: Sequelize;
  redis: Redis;
  sms: FakeSmsProvider;
  media: FakeMediaProvider;
  face: FakeFaceProvider;
  settings: SettingsService;
  /** Truncates every table and clears app keys in Redis; call in beforeEach. */
  reset(): Promise<void>;
  close(): Promise<void>;
}

/** Boots the real AppModule with production HTTP configuration. */
export async function createTestApp(): Promise<TestApp> {
  const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
  const app = moduleRef.createNestApplication<NestExpressApplication>({ bufferLogs: true, rawBody: true });
  configureApp(app);
  await app.init();

  const sequelize = app.get<Sequelize>(getConnectionToken());
  const redis = app.get<Redis>(REDIS);
  const face = app.get<FakeFaceProvider>(FaceProvider);
  const media = app.get<FakeMediaProvider>(MediaProvider);
  const sms = app.get<FakeSmsProvider>(SmsProvider);
  const settings = app.get(SettingsService);

  const tables = (
    await sequelize.query<{ tablename: string }>(
      `SELECT tablename FROM pg_tables WHERE schemaname = 'public'
       AND tablename NOT IN ('schema_migrations', 'spatial_ref_sys')`,
      { type: QueryTypes.SELECT },
    )
  ).map((t) => `"${t.tablename}"`);

  return {
    app,
    http: request(app.getHttpServer()),
    sequelize,
    redis,
    sms,
    media,
    face,
    settings,
    async reset() {
      await sequelize.query(`TRUNCATE ${tables.join(', ')} RESTART IDENTITY CASCADE`);
      // App keys only: BullMQ keys stay so running workers aren't disturbed.
      for (const pattern of ['rl:*', 'auth:*']) {
        const keys = await redis.keys(pattern);
        if (keys.length > 0) await redis.del(...keys);
      }
      sms.outbox.clear();
      media.destroyed.length = 0;
      face.labels = [];
      face.faces = 1;
      settings.invalidate();
    },
    async close() {
      await app.close();
    },
  };
}

/** Retries `fn` until it stops throwing or the deadline passes (for background jobs). */
export async function eventually<T>(fn: () => Promise<T>, timeoutMs = 10_000, intervalMs = 100): Promise<T> {
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    try {
      return await fn();
    } catch (err) {
      if (Date.now() > deadline) throw err;
      await new Promise((r) => setTimeout(r, intervalMs));
    }
  }
}
