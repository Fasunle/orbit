import { Global, Logger, Module } from '@nestjs/common';
import { SequelizeModule } from '@nestjs/sequelize';

import { AppConfig } from '../config/app-config';
import { ALL_MODELS } from './models';
import { sequelizeOptions } from './sequelize.factory';

const featureModels = SequelizeModule.forFeature(ALL_MODELS);

/**
 * Registers the Sequelize connection and every model so services can `@InjectModel(X)`
 * and `@InjectConnection()` (for transactions). The schema is owned by Umzug migrations;
 * `synchronize` is always off.
 */
@Global()
@Module({
  imports: [
    SequelizeModule.forRootAsync({
      inject: [AppConfig],
      useFactory: (config: AppConfig) => {
        const logger = new Logger('SQL');
        return {
          ...sequelizeOptions({
            url: config.get('DATABASE_URL'),
            poolMax: config.get('DATABASE_POOL_MAX'),
            ssl: config.get('DATABASE_SSL'),
            logSql: config.get('DATABASE_LOG_SQL'),
            logger: (sql) => logger.debug(sql),
          }),
          uri: config.get('DATABASE_URL'),
          autoLoadModels: false,
          synchronize: false,
          retryAttempts: 3,
        };
      },
    }),
    featureModels,
  ],
  exports: [featureModels],
})
export class DatabaseModule {}
