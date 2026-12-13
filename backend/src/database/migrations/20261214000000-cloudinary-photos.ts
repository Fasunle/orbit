import type { MigrationFn } from '../umzug';

/**
 * Photos are now uploaded by clients straight to Cloudinary. The server stores the asset
 * identity (public id + version) and metadata from the verified upload response; display
 * and thumbnail renditions are Cloudinary transformations, so no resized copies are stored.
 */
export const up: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(
    /* sql */ `
    ALTER TABLE photos RENAME COLUMN original_key TO public_id;
    ALTER TABLE photos DROP COLUMN resized_key, DROP COLUMN thumb_key;
    ALTER TABLE photos ALTER COLUMN mime_type DROP NOT NULL;
    ALTER TABLE photos RENAME COLUMN mime_type TO format;
    ALTER TABLE photos
      ADD COLUMN provider       text NOT NULL DEFAULT 'cloudinary',
      ADD COLUMN version        bigint,
      ADD COLUMN asset_id       text,
      ADD COLUMN width          integer CHECK (width > 0),
      ADD COLUMN height         integer CHECK (height > 0),
      ADD COLUMN upload_expires_at timestamptz,
      ADD COLUMN moderated_at   timestamptz;
    ALTER TABLE photos ADD CONSTRAINT photos_public_id_key UNIQUE (public_id);
    -- An uploaded photo always has its version; a pending reservation never does.
    ALTER TABLE photos ADD CONSTRAINT photos_uploaded_has_version
      CHECK ((uploaded_at IS NULL) = (version IS NULL));
    -- Reservations that were never confirmed, for cleanup.
    CREATE INDEX photos_unconfirmed_idx ON photos (upload_expires_at) WHERE uploaded_at IS NULL AND deleted_at IS NULL;
    `,
    { transaction },
  );
};

export const down: MigrationFn = async ({ context: { sequelize, transaction } }) => {
  await sequelize.query(
    /* sql */ `
    DROP INDEX IF EXISTS photos_unconfirmed_idx;
    ALTER TABLE photos DROP CONSTRAINT IF EXISTS photos_uploaded_has_version;
    ALTER TABLE photos DROP CONSTRAINT IF EXISTS photos_public_id_key;
    ALTER TABLE photos
      DROP COLUMN provider, DROP COLUMN version, DROP COLUMN asset_id, DROP COLUMN width,
      DROP COLUMN height, DROP COLUMN upload_expires_at, DROP COLUMN moderated_at;
    ALTER TABLE photos RENAME COLUMN format TO mime_type;
    UPDATE photos SET mime_type = 'image/jpeg' WHERE mime_type IS NULL;
    ALTER TABLE photos ALTER COLUMN mime_type SET NOT NULL;
    ALTER TABLE photos ADD COLUMN resized_key text, ADD COLUMN thumb_key text;
    ALTER TABLE photos RENAME COLUMN public_id TO original_key;
    `,
    { transaction },
  );
};
