import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { foodDetailSchema } from '../src/modules/foods/foods.schemas';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, validRegister } from './setup-app';

describe('barcode lookup via Open Food Facts (e2e, stubbed HTTP)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let calls = 0;
  const offFetch = ((url: string) => {
    calls += 1;
    if (url.includes('/7790000000001.json')) {
      return Promise.resolve(
        Response.json({
          status: 1,
          code: '7790000000001',
          product: {
            product_name: 'Yerba mate',
            brands: 'Demo',
            nutriments: { 'energy-kcal_100g': 300, proteins_100g: 11 },
          },
        }),
      );
    }
    return Promise.resolve(new Response('{}', { status: 404 }));
  }) as unknown as typeof fetch;

  beforeAll(async () => {
    ({ app, prisma } = await createTestApp({ OFF_ENABLED: 'true' }, offFetch));
  });
  beforeEach(async () => {
    await resetDb(prisma);
    calls = 0;
  });
  afterAll(async () => {
    await app.close();
  });

  it('imports an unknown barcode once, caches it with OFF attribution, keeps unknowns null', async () => {
    const http = app.getHttpServer() as App;
    const reg = await request(http)
      .post('/v1/auth/register')
      .send(validRegister('off@example.com'))
      .expect(201);
    const auth = { Authorization: `Bearer ${reg.body.accessToken as string}` };
    const first = foodDetailSchema.parse(
      (await request(http).get('/v1/foods/barcode/7790000000001').set(auth).expect(200)).body,
    );
    expect(first.source).toMatchObject({
      code: 'OFF',
      label: 'Open Food Facts',
      reference: '7790000000001',
      isSynthetic: false,
    });
    expect(first.nutrientsPer100g.fatG).toBeNull();
    await request(http).get('/v1/foods/barcode/7790000000001').set(auth).expect(200);
    expect(calls).toBe(1);
    await request(http).get('/v1/foods/barcode/7790000000002').set(auth).expect(404);
  });
});
