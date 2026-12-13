// @ts-check
/**
 * Two projects share one coverage report:
 * - unit:        src/**\/*.spec.ts, no I/O.
 * - integration: test/**\/*.int-spec.ts, the real AppModule over HTTP against real Postgres
 *                (PostGIS) and Redis. See test/support/env.ts for connection settings.
 *
 * Both compile with the @nestjs/swagger plugin so DTO metadata matches production builds.
 * Plain JS so Jest can load it without ts-node.
 */

/** @type {import('jest').Config['transform']} */
const transform = {
  '^.+\\.ts$': [
    'ts-jest',
    {
      tsconfig: '<rootDir>/tsconfig.json',
      astTransformers: { before: ['<rootDir>/test/support/swagger-plugin.transformer.js'] },
    },
  ],
};

const shared = {
  rootDir: '.',
  moduleFileExtensions: ['js', 'json', 'ts'],
  testEnvironment: 'node',
  transform,
};

/** @type {import('jest').Config} */
module.exports = {
  projects: [
    { ...shared, displayName: 'unit', testMatch: ['<rootDir>/src/**/*.spec.ts'] },
    {
      ...shared,
      displayName: 'integration',
      testMatch: ['<rootDir>/test/**/*.int-spec.ts'],
      setupFiles: ['<rootDir>/test/support/env.ts'],
      globalSetup: '<rootDir>/test/support/global-setup.ts',
      // Jest 29 has no per-project testTimeout; this file sets it for integration tests only.
      setupFilesAfterEnv: ['<rootDir>/test/support/timeout.ts'],
    },
  ],
  collectCoverageFrom: [
    'src/**/*.ts',
    '!src/**/*.spec.ts',
    '!src/main.ts',
    '!src/instrument.ts',
    // Thin CLI entry points; the logic they call (migrator, seed) is covered by tests.
    '!src/database/cli/**',
    // Applied by the integration global setup, outside the instrumented test runtime.
    '!src/database/migrations/**',
  ],
  coverageDirectory: 'coverage',
  coverageReporters: ['text-summary', 'text', 'lcov'],
  coverageThreshold: {
    global: { statements: 75, branches: 75, functions: 75, lines: 75 },
  },
};
