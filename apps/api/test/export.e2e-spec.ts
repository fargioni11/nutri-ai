import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { addDays, todayIn } from '../src/common/dates';
import { dataExportSchema } from '../src/modules/me/data-export';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, seedFoods, validProfile, validRegister } from './setup-app';

describe('Data export (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let foods: Awaited<ReturnType<typeof seedFoods>>;

  const auth = (t: string) => ({ Authorization: `Bearer ${t}` });
  const register = async (email: string) => {
    const res = await request(http)
      .post('/v1/auth/register')
      .send(validRegister(email))
      .expect(201);
    const t = res.body.accessToken as string;
    await request(http).put('/v1/me/profile').set(auth(t)).send(validProfile).expect(200);
    return t;
  };

  beforeAll(async () => {
    ({ app, prisma } = await createTestApp());
    http = app.getHttpServer();
  });
  beforeEach(async () => {
    await resetDb(prisma);
    foods = await seedFoods(prisma);
  });
  afterAll(async () => {
    await app.close();
  });

  it('exports every personal section as a JSON download without secrets', async () => {
    const token = await register('export@example.com');
    const other = await register('other@example.com');
    const today = todayIn(validProfile.timezone);
    const yesterday = addDays(today, -1);

    await request(http)
      .post('/v1/diary/entries')
      .set(auth(token))
      .send({
        clientId: randomUUID(),
        date: today,
        mealType: 'lunch',
        foodId: foods.peanuts.id,
        grams: 30,
      })
      .expect(201);
    await request(http)
      .post('/v1/hydration/entries')
      .set(auth(token))
      .send({ clientId: randomUUID(), date: today, amountMl: 250 })
      .expect(201);
    const weight = (
      await request(http)
        .put(`/v1/weights/${yesterday}`)
        .set(auth(token))
        .send({ weightKg: 64.9, source: 'health' })
        .expect(200)
    ).body;
    expect(weight).toMatchObject({ weightKg: 64.9, source: 'health' });
    await request(http)
      .put(`/v1/weights/${today}`)
      .set(auth(token))
      .send({ weightKg: 64.5 })
      .expect(200);
    await request(http)
      .post('/v1/foods')
      .set(auth(token))
      .send({ name: 'Budín casero', nutrientsPer100g: { energyKcal: 380 } })
      .expect(201);
    await request(http)
      .post('/v1/recipes')
      .set(auth(token))
      .send({
        name: 'Arroz con maní',
        servings: 2,
        ingredients: [{ foodId: foods.rice.id, grams: 160 }],
      })
      .expect(201);
    await request(http)
      .put(`/v1/shopping-list/items/${randomUUID()}`)
      .set(auth(token))
      .send({ label: 'Yerba', grams: null, checked: false })
      .expect(200);
    await request(http)
      .put('/v1/coach/settings')
      .set(auth(token))
      .send({ memoryEnabled: true })
      .expect(200);
    await request(http)
      .post('/v1/coach/memory')
      .set(auth(token))
      .send({ text: 'Prefiero desayunos salados' })
      .expect(201);
    await request(http)
      .post('/v1/coach/messages')
      .set(auth(token))
      .send({ message: 'Ideas de cena' })
      .expect(200);
    // Another person's data must never leak into the export.
    await request(http)
      .put(`/v1/weights/${today}`)
      .set(auth(other))
      .send({ weightKg: 80 })
      .expect(200);

    const res = await request(http).get('/v1/me/export').set(auth(token)).expect(200);
    expect(res.headers['content-disposition']).toBe(
      `attachment; filename="nutri-ai-export-${res.body.generatedAt.slice(0, 10)}.json"`,
    );
    expect(res.headers['cache-control']).toBe('no-store');
    const data = dataExportSchema.parse(res.body);

    expect(data.account).toMatchObject({ email: 'export@example.com', displayName: 'Tester' });
    expect(data.profile).toMatchObject({ heightCm: 165, timezone: validProfile.timezone });
    expect(data.targets).toMatchObject({ method: 'mifflin_st_jeor_v1' });
    expect(data.diary).toHaveLength(1);
    // Unknown nutrients stay null (unknown ≠ zero); known ones are the stored snapshot.
    expect(data.diary[0]).toMatchObject({
      grams: 30,
      energyKcal: 175.5,
      fiberG: null,
      sodiumMg: null,
    });
    expect(data.diary[0]!.food).toMatchObject({
      name: 'Maní tostado',
      sourceCode: 'SYNTHETIC_DEMO',
    });
    expect(data.hydration).toEqual([expect.objectContaining({ date: today, amountMl: 250 })]);
    expect(data.weights).toEqual([
      { date: yesterday, weightKg: 64.9, source: 'health' },
      { date: today, weightKg: 64.5, source: 'manual' },
    ]);
    expect(data.ownFoods).toEqual([expect.objectContaining({ name: 'Budín casero' })]);
    expect(data.recipes).toEqual([
      expect.objectContaining({
        name: 'Arroz con maní',
        servings: 2,
        ingredients: [expect.objectContaining({ grams: 160 })],
      }),
    ]);
    expect(data.shoppingList).toEqual([expect.objectContaining({ label: 'Yerba', grams: null })]);
    expect(data.coach).toMatchObject({
      memoryEnabled: true,
      memory: [{ text: 'Prefiero desayunos salados' }],
    });
    expect(data.aiUsage).toEqual([expect.objectContaining({ kind: 'coach', isSimulated: true })]);

    const raw = JSON.stringify(res.body);
    for (const secret of ['passwordHash', 'tokenHash', 'searchText', 'refreshToken', 'argon2']) {
      expect(raw).not.toContain(secret);
    }
    // The coach message itself was never stored, so it cannot be exported.
    expect(raw).not.toContain('Ideas de cena');
  });

  it('works for an account with no data and requires authentication', async () => {
    await request(http).get('/v1/me/export').expect(401);
    const res = await request(http)
      .post('/v1/auth/register')
      .send(validRegister('empty@example.com'))
      .expect(201);
    const data = dataExportSchema.parse(
      (await request(http).get('/v1/me/export').set(auth(res.body.accessToken)).expect(200)).body,
    );
    expect(data.profile).toBeNull();
    expect(data.targets).toBeNull();
    expect(data.diary).toEqual([]);
    expect(data.coach).toEqual({
      memoryEnabled: false,
      consentVersion: null,
      consentedAt: null,
      memory: [],
    });
  });

  it('is rate limited (3 per minute)', async () => {
    // Throttle counters are per app instance and route: use a fresh one.
    const fresh = await createTestApp();
    try {
      const server = fresh.app.getHttpServer();
      const res = await request(server)
        .post('/v1/auth/register')
        .send(validRegister('limit@example.com'))
        .expect(201);
      const headers = auth(res.body.accessToken);
      for (let i = 0; i < 3; i++)
        await request(server).get('/v1/me/export').set(headers).expect(200);
      await request(server).get('/v1/me/export').set(headers).expect(429);
    } finally {
      await fresh.app.close();
    }
  });
});
