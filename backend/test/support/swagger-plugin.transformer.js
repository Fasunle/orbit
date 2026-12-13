// Applies the @nestjs/swagger CLI plugin inside ts-jest, as `nest build` does, so DTO
// properties documented by type and JSDoc show up in the OpenAPI document under test.
const transformer = require('@nestjs/swagger/plugin');

module.exports.name = 'nestjs-swagger-transformer';
// Bump when the options change so ts-jest invalidates its cache.
module.exports.version = 1;
module.exports.factory = (cs) =>
  transformer.before({ classValidatorShim: true, introspectComments: true }, cs.program);
