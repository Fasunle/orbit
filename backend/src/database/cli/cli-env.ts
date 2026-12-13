import 'reflect-metadata';

import { parseEnv } from '../../config/env.schema';
import { createSequelize } from '../sequelize.factory';

/** Loads `.env` (if present) and builds a Sequelize connection for CLI scripts. */
export function cliSequelize() {
  try {
    process.loadEnvFile?.('.env');
  } catch {
    // no .env file: rely on the real environment
  }
  const env = parseEnv(process.env);
  return {
    env,
    sequelize: createSequelize({
      url: env.DATABASE_URL,
      ssl: env.DATABASE_SSL,
      poolMax: 2,
      logSql: env.DATABASE_LOG_SQL,
    }),
  };
}
