import 'reflect-metadata';

import { createSequelize } from '../../src/database/sequelize.factory';
import { createMigrator } from '../../src/database/umzug';
import { assertTestDatabase } from './env';

/** Once per test run: recreate the schema and apply every migration. */
export default async function globalSetup(): Promise<void> {
  const url = process.env.DATABASE_URL!;
  assertTestDatabase(url);
  const sequelize = createSequelize({ url, poolMax: 2 });
  try {
    await sequelize.authenticate().catch((err: Error) => {
      throw new Error(
        `Integration tests need Postgres+PostGIS at ${new URL(url).host} (${err.message}). ` +
          'Start it with `docker compose up -d postgres redis` or set TEST_DATABASE_URL.',
      );
    });
    await sequelize.query('DROP SCHEMA IF EXISTS public CASCADE; CREATE SCHEMA public;');
    await createMigrator(sequelize, { silent: true }).up();
  } finally {
    await sequelize.close();
  }
}
