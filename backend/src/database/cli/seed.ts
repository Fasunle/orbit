import { seedDatabase } from '../seed/seed';
import { cliSequelize } from './cli-env';

async function main(): Promise<void> {
  const { env, sequelize } = cliSequelize();
  try {
    const r = await seedDatabase(sequelize, env);
    console.log(
      `Seeded ${r.interests} interests, ${r.products} products, ${r.settings} settings; ` +
        `demo users: ${r.demoUsersCreated} new, ${r.demoUsersTotal} total`,
    );
  } finally {
    await sequelize.close();
  }
}

main().catch((err: unknown) => {
  console.error(err);
  process.exit(1);
});
