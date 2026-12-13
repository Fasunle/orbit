import { writeFileSync } from 'node:fs';
import path from 'node:path';

import { createMigrator } from '../umzug';
import { cliSequelize } from './cli-env';

const TEMPLATE = `import type { MigrationFn } from '../umzug';

export const up: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(\`\`, { transaction });
};

export const down: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(\`\`, { transaction });
};
`;

async function main(): Promise<void> {
  const [command = 'up', arg] = process.argv.slice(2);

  if (command === 'create') {
    if (!arg) throw new Error('Usage: db:migrate:create <name>');
    const stamp = new Date().toISOString().replace(/\D/g, '').slice(0, 14);
    const file = path.join(__dirname, '..', 'migrations', `${stamp}-${arg}.ts`);
    writeFileSync(file, TEMPLATE, { flag: 'wx' });
    console.log(`Created ${file}`);
    return;
  }

  const { env, sequelize } = cliSequelize();
  const migrator = createMigrator(sequelize);
  try {
    switch (command) {
      case 'up':
        await migrator.up();
        break;
      case 'down':
        await migrator.down();
        break;
      case 'status': {
        const executed = await migrator.executed();
        const pending = await migrator.pending();
        console.table([
          ...executed.map((m) => ({ name: m.name, state: 'executed' })),
          ...pending.map((m) => ({ name: m.name, state: 'pending' })),
        ]);
        break;
      }
      case 'reset':
        if (env.NODE_ENV === 'production') throw new Error('Refusing to reset a production database');
        await migrator.down({ to: 0 });
        break;
      default:
        throw new Error(`Unknown command "${command}" (use up | down | status | reset | create <name>)`);
    }
  } finally {
    await sequelize.close();
  }
}

main().catch((err: unknown) => {
  console.error(err);
  process.exit(1);
});
