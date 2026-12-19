import { Sequelize, type SequelizeOptions } from 'sequelize-typescript';

import { ALL_MODELS } from './models';

export interface DatabaseOptions {
  url: string;
  poolMax?: number;
  ssl?: boolean;
  logSql?: boolean;
  logger?: (sql: string) => void;
}

/** Shared options so the Nest app, the migration CLI and tests build identical connections. */
export function sequelizeOptions(opts: DatabaseOptions): SequelizeOptions {
  return {
    dialect: 'postgres',
    models: ALL_MODELS,
    logging: opts.logSql ? (opts.logger ?? console.log) : false,
    pool: { max: opts.poolMax ?? 10, min: 0, idle: 10_000, acquire: 30_000 },
    dialectOptions: opts.ssl ? { ssl: { require: true, rejectUnauthorized: false } } : {},
    define: { underscored: true, timestamps: true, freezeTableName: true },
    // Every connection runs in UTC, so now(), current_date and timestamptz casts in SQL never
    // depend on server settings. Per-user calendar logic lives in src/common/time.
    timezone: '+00:00',
    // The schema is owned by migrations; never let Sequelize create or alter tables.
    sync: undefined,
  };
}

export function createSequelize(opts: DatabaseOptions): Sequelize {
  return new Sequelize(opts.url, sequelizeOptions(opts));
}
