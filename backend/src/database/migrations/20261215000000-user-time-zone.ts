import type { MigrationFn } from '../umzug';

/**
 * Each user's IANA time zone: the zone in which "today", "midnight" and age are worked out
 * for them (src/common/time). Kept in sync from the X-Time-Zone request header. The app
 * validates names against the tz database; the CHECK only stops obvious garbage.
 */
export const up: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(
    /* sql */ `
    ALTER TABLE users
      ADD COLUMN time_zone text NOT NULL DEFAULT 'Africa/Lagos'
        CONSTRAINT users_time_zone_format
        CHECK (length(time_zone) <= 64 AND time_zone ~ '^[A-Za-z][A-Za-z0-9_+-]*(/[A-Za-z0-9_+-]+)*$');
    `,
    { transaction },
  );
};

export const down: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(/* sql */ `ALTER TABLE users DROP COLUMN time_zone;`, { transaction });
};
