import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { createTestApp } from './setup-app';

describe('rate limiting (e2e)', () => {
  let app: NestExpressApplication;

  beforeAll(async () => {
    ({ app } = await createTestApp({ AUTH_RATE_LIMIT_PER_MIN: '3' }));
  });
  afterAll(async () => {
    await app.close();
  });

  it('limits credential endpoints and answers with a problem document', async () => {
    const http = app.getHttpServer() as App;
    const attempt = () =>
      request(http).post('/v1/auth/login').send({ email: 'x@y.co', password: 'nope-nope' });
    for (let i = 0; i < 3; i += 1) expect((await attempt()).status).toBe(401);
    const blocked = await attempt();
    expect(blocked.status).toBe(429);
    expect(blocked.body.code).toBe('RATE_LIMITED');
    // Non-auth routes use the general bucket and stay available.
    await request(http).get('/v1/health').expect(200);
  });
});
