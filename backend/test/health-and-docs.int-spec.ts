import type { OpenAPIObject } from '@nestjs/swagger';

import { createTestApp, type TestApp } from './support/test-app';

describe('health and API docs', () => {
  let t: TestApp;

  beforeAll(async () => {
    t = await createTestApp();
  });
  afterAll(() => t.close());

  it('reports Postgres and Redis as up', async () => {
    const res = await t.http.get('/health').expect(200);
    expect(res.body).toMatchObject({
      status: 'ok',
      checks: { database: { status: 'up' }, redis: { status: 'up' } },
    });
    expect(res.headers['x-request-id']).toBeDefined();
  });

  it('applies security headers and hides the framework', async () => {
    const res = await t.http.get('/health');
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    expect(res.headers['x-powered-by']).toBeUndefined();
  });

  it('returns the standard error shape for unknown routes', async () => {
    const res = await t.http.get('/v1/does-not-exist').expect(404);
    expect(res.body).toEqual({ error: { code: 'NOT_FOUND', message: expect.any(String), details: {} } });
  });

  it('rejects bodies over the JSON size limit', async () => {
    const res = await t.http
      .post('/v1/auth/otp/request')
      .set('Content-Type', 'application/json')
      .send(JSON.stringify({ phone: 'x'.repeat(200_000) }))
      .expect(413);
    expect(res.body.error.code).toBe('PAYLOAD_TOO_LARGE');
  });

  it('rejects malformed JSON with BAD_REQUEST', async () => {
    const res = await t.http
      .post('/v1/auth/otp/request')
      .set('Content-Type', 'application/json')
      .send('{"phone":')
      .expect(400);
    expect(res.body.error.code).toBe('BAD_REQUEST');
  });

  it('serves Swagger UI', async () => {
    const res = await t.http.get('/docs').redirects(1).expect(200);
    expect(res.text).toContain('swagger-ui');
  });

  describe('OpenAPI document', () => {
    let doc: OpenAPIObject;

    beforeAll(async () => {
      doc = (await t.http.get('/docs/openapi.json').expect(200)).body as OpenAPIObject;
    });

    const operations = () =>
      Object.entries(doc.paths).flatMap(([path, item]) =>
        Object.entries(item as Record<string, Record<string, unknown>>).map(([method, op]) => ({
          id: `${method.toUpperCase()} ${path}`,
          op: op as {
            summary?: string;
            operationId?: string;
            tags?: string[];
            security?: unknown[];
            responses: Record<string, { content?: Record<string, { schema?: unknown }> }>;
          },
        })),
      );

    it('documents every route with a summary, a tag and a success response', () => {
      const ops = operations();
      expect(ops.length).toBeGreaterThanOrEqual(20);
      for (const { id, op } of ops) {
        expect({ id, summary: Boolean(op.summary) }).toEqual({ id, summary: true });
        expect({ id, tags: op.tags?.length ?? 0 }).toEqual({ id, tags: 1 });
        const success = Object.keys(op.responses).filter((s) => s.startsWith('2'));
        expect({ id, success: success.length > 0 }).toEqual({ id, success: true });
      }
    });

    it('documents auth and error responses on every protected route', () => {
      for (const { id, op } of operations().filter((o) => o.op.security?.length)) {
        expect({ id, has401: '401' in op.responses }).toEqual({ id, has401: true });
      }
    });

    it('uses the shared error schema for every error response', () => {
      for (const { id, op } of operations()) {
        for (const [status, response] of Object.entries(op.responses)) {
          if (Number(status) < 400) continue;
          const schema = JSON.stringify(response.content?.['application/json']?.schema ?? {});
          expect({ id, status, usesErrorSchema: schema.includes('ErrorResponse') }).toEqual({
            id,
            status,
            usesErrorSchema: true,
          });
        }
      }
    });

    it('has unique operation ids for client generation', () => {
      const ids = operations().map((o) => o.op.operationId);
      expect(new Set(ids).size).toBe(ids.length);
    });

    it('describes DTO fields from the swagger plugin', () => {
      const schemas = doc.components?.schemas as Record<string, { properties?: Record<string, unknown> }>;
      expect(Object.keys(schemas.ConfirmUploadDto?.properties ?? {})).toEqual(
        expect.arrayContaining(['public_id', 'version', 'signature', 'bytes', 'format', 'width', 'height']),
      );
      expect(Object.keys(schemas.ProfileResponse?.properties ?? {})).toEqual(
        expect.arrayContaining(['firstName', 'age', 'interests', 'completeness']),
      );
    });
  });
});
