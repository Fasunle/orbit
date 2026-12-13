import { Global, Injectable, Logger, Module } from '@nestjs/common';
import { InjectModel } from '@nestjs/sequelize';
import type { Transaction } from 'sequelize';

import { AppSetting } from '../../database/models';
import { SETTINGS, type SettingKey, type SettingValue } from './settings.registry';

const CACHE_TTL_MS = 30_000;

/**
 * Typed access to `app_settings` with a short in-process cache. Every instance re-reads
 * within 30 s of an admin change, which is fine for prices and costs.
 */
@Injectable()
export class SettingsService {
  private readonly logger = new Logger(SettingsService.name);
  private cache: { at: number; values: Map<string, unknown> } | null = null;

  constructor(@InjectModel(AppSetting) private readonly settings: typeof AppSetting) {}

  async get<K extends SettingKey>(key: K): Promise<SettingValue<K>> {
    const values = await this.load();
    const def = SETTINGS[key];
    if (!values.has(key)) return def.default as SettingValue<K>;
    const parsed = def.schema.safeParse(values.get(key));
    if (!parsed.success) {
      this.logger.warn(`Setting ${key} is invalid in the database; using default`);
      return def.default as SettingValue<K>;
    }
    return parsed.data as SettingValue<K>;
  }

  async set<K extends SettingKey>(
    key: K,
    value: SettingValue<K>,
    opts: { adminId?: string; transaction?: Transaction } = {},
  ): Promise<void> {
    const valid = SETTINGS[key].schema.parse(value) as unknown;
    await this.settings.upsert(
      { key, value: valid, description: SETTINGS[key].description, updatedBy: opts.adminId ?? null },
      { transaction: opts.transaction },
    );
    this.cache = null;
  }

  /** Drops the cache so the next read hits the database (after out-of-band changes). */
  invalidate(): void {
    this.cache = null;
  }

  async all(): Promise<Record<SettingKey, unknown>> {
    const out = {} as Record<SettingKey, unknown>;
    for (const key of Object.keys(SETTINGS) as SettingKey[]) out[key] = await this.get(key);
    return out;
  }

  private async load(): Promise<Map<string, unknown>> {
    if (this.cache && Date.now() - this.cache.at < CACHE_TTL_MS) return this.cache.values;
    const rows = await this.settings.findAll({ attributes: ['key', 'value'], raw: true });
    const values = new Map(rows.map((r) => [r.key, r.value]));
    this.cache = { at: Date.now(), values };
    return values;
  }
}

@Global()
@Module({ providers: [SettingsService], exports: [SettingsService] })
export class SettingsModule {}
