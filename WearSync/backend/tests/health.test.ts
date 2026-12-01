import request from 'supertest';

import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';

describe('WearSync Backend Phase 6 Foundation', () => {
  const app = createApp();

  it('GET /api/health returns 200 and service readiness metadata', async () => {
    const response = await request(app).get('/api/health');

    expect(response.status).toBe(200);
    expect(response.body.success).toBe(true);
    expect(response.body.service).toBe('wearsync-backend');
    expect(typeof response.body.timestamp).toBe('string');
  });

  it('GET /api/docs.json serves OpenAPI 3.0 specification', async () => {
    const response = await request(app).get('/api/docs.json');

    expect(response.status).toBe(200);
    expect(response.body.openapi).toBe('3.0.3');
    expect(response.body.info.title).toBe('WearSync Companion API');
  });

  it('returns structured 404 JSON envelope for unknown routes', async () => {
    const response = await request(app).get('/api/non-existent-route');

    expect(response.status).toBe(404);
    expect(response.body.success).toBe(false);
    expect(response.body.error.code).toBe('NOT_FOUND');
  });

  it('validates backend environment variables with Zod', () => {
    const valid = parseEnv({ PORT: '4500', NODE_ENV: 'test' });
    expect(valid.PORT).toBe(4500);
    expect(valid.NODE_ENV).toBe('test');

    expect(() => parseEnv({ PORT: 'invalid-port' })).toThrow(
      /Invalid backend environment configuration/,
    );
  });
});
