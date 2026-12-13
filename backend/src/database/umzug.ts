import path from 'node:path';

import type { Transaction } from 'sequelize';
import type { Sequelize } from 'sequelize-typescript';
import { SequelizeStorage, Umzug } from 'umzug';

export interface MigrationContext {
  sequelize: Sequelize;
  /** Every migration runs in its own transaction; pass it to every query. */
  transaction: Transaction;
}

export type MigrationFn = (params: { name: string; context: MigrationContext }) => Promise<void>;

interface MigrationModule {
  up: MigrationFn;
  down?: MigrationFn;
}

/**
 * Migrations live in `src/database/migrations` as `.ts` (run with tsx in dev) and are compiled
 * to `.js` in `dist` for production.
 */
export function createMigrator(sequelize: Sequelize, opts: { silent?: boolean } = {}) {
  const ext = __filename.endsWith('.ts') ? 'ts' : 'js';
  const glob = path.join(__dirname, 'migrations', `*.${ext}`).replace(/\\/g, '/');

  const run = (name: string, fn: MigrationFn) =>
    sequelize.transaction((transaction) => fn({ name, context: { sequelize, transaction } }));

  return new Umzug<Sequelize>({
    migrations: {
      glob,
      resolve: ({ name, path: file }) => {
        const migrationName = name.replace(/\.(ts|js)$/, '');
        // eslint-disable-next-line @typescript-eslint/no-require-imports
        const mod = require(file!) as MigrationModule;
        return {
          name: migrationName,
          up: () => run(migrationName, mod.up),
          down: () => {
            if (!mod.down) throw new Error(`Migration ${migrationName} cannot be reverted`);
            return run(migrationName, mod.down);
          },
        };
      },
    },
    context: sequelize,
    storage: new SequelizeStorage({ sequelize, tableName: 'schema_migrations' }),
    logger: opts.silent ? undefined : console,
  });
}
