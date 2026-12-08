import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { todayIn } from '../src/common/dates';
import { authSessionSchema } from '../src/modules/auth/auth.schemas';
import { daySummarySchema, diaryEntrySchema } from '../src/modules/diary/diary.schemas';
import { foodDetailSchema, foodPageSchema } from '../src/modules/foods/foods.schemas';
import { meSchema, profileResultSchema } from '../src/modules/me/me.schemas';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, seedFoods, validProfile, validRegister } from './setup-app';

describe('Nutri AI API (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let foods: Awaited<ReturnType<typeof seedFoods>>;
  const today = todayIn('America/Argentina/Buenos_Aires');

  const register = async (email: string) => {
    const res = await request(http)
      .post('/v1/auth/register')
      .send(validRegister(email))
      .expect(201);
    return authSessionSchema.parse(res.body);
  };
  const authed = (token: string) => ({ Authorization: `Bearer ${token}` });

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

  describe('health', () => {
    it('reports status and that AI is simulated', async () => {
      const res = await request(http).get('/v1/health').expect(200);
      expect(res.body).toEqual({
        status: 'ok',
        authProvider: 'local',
        aiProvider: 'mock',
        aiSimulated: true,
      });
    });
  });

  describe('auth', () => {
    it('registers (email normalized) and returns a session', async () => {
      const s = await register('  Ana@Example.COM ');
      expect(s.user.email).toBe('ana@example.com');
      expect(s.user.onboardingCompleted).toBe(false);
    });

    it('requires adult confirmation and current terms', async () => {
      const res = await request(http)
        .post('/v1/auth/register')
        .send({ ...validRegister('a@b.co'), confirmedAdult: false, acceptedTermsVersion: 'old' })
        .expect(400);
      expect(res.body.code).toBe('VALIDATION_FAILED');
      expect(res.headers['content-type']).toContain('application/problem+json');
      const fields = res.body.errors.map((e: { field: string }) => e.field);
      expect(fields).toEqual(expect.arrayContaining(['confirmedAdult', 'acceptedTermsVersion']));
    });

    it('rejects duplicate emails', async () => {
      await register('dup@example.com');
      const res = await request(http)
        .post('/v1/auth/register')
        .send(validRegister('dup@example.com'))
        .expect(409);
      expect(res.body.code).toBe('EMAIL_TAKEN');
    });

    it('does not reveal whether an email exists on login', async () => {
      await register('known@example.com');
      const a = await request(http)
        .post('/v1/auth/login')
        .send({ email: 'known@example.com', password: 'wrong-password' });
      const b = await request(http)
        .post('/v1/auth/login')
        .send({ email: 'nobody@example.com', password: 'wrong-password' });
      expect(a.status).toBe(401);
      expect(b.status).toBe(401);
      expect(a.body.code).toBe(b.body.code);
    });

    it('rotates refresh tokens and revokes the family on reuse', async () => {
      const s = await register('rot@example.com');
      const r1 = await request(http)
        .post('/v1/auth/refresh')
        .send({ refreshToken: s.refreshToken })
        .expect(200);
      const s2 = authSessionSchema.parse(r1.body);
      expect(s2.refreshToken).not.toBe(s.refreshToken);
      // Reusing the old token is detected and kills the newest one too.
      await request(http)
        .post('/v1/auth/refresh')
        .send({ refreshToken: s.refreshToken })
        .expect(401);
      await request(http)
        .post('/v1/auth/refresh')
        .send({ refreshToken: s2.refreshToken })
        .expect(401);
    });

    it('a concurrent double use of one refresh token revokes the whole family', async () => {
      const s = await register('race@example.com');
      const [a, b] = await Promise.all([
        request(http).post('/v1/auth/refresh').send({ refreshToken: s.refreshToken }),
        request(http).post('/v1/auth/refresh').send({ refreshToken: s.refreshToken }),
      ]);
      const winner = [a, b].find((r) => r.status === 200);
      expect([a.status, b.status].sort()).toEqual([200, 401]);
      // The winner's rotated token is dead too: the attacker cannot keep the session.
      await request(http)
        .post('/v1/auth/refresh')
        .send({ refreshToken: winner!.body.refreshToken })
        .expect(401);
    });

    it('logout revokes the refresh token', async () => {
      const s = await register('out@example.com');
      await request(http)
        .post('/v1/auth/logout')
        .send({ refreshToken: s.refreshToken })
        .expect(204);
      await request(http)
        .post('/v1/auth/refresh')
        .send({ refreshToken: s.refreshToken })
        .expect(401);
    });

    it('rejects missing, malformed and forged tokens', async () => {
      await request(http).get('/v1/me').expect(401);
      await request(http).get('/v1/me').set(authed('not-a-jwt')).expect(401);
      const forged =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIwMDAwMDAwMC0wMDAwLTQwMDAtODAwMC0wMDAwMDAwMDAwMDEifQ.c2lnbmF0dXJl';
      await request(http).get('/v1/me').set(authed(forged)).expect(401);
    });
  });

  describe('onboarding', () => {
    it('stores the profile and returns backend-computed targets', async () => {
      const s = await register('onb@example.com');
      const res = await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send(validProfile)
        .expect(200);
      const body = profileResultSchema.parse(res.body);
      expect(body.targets.method).toBe('mifflin_st_jeor_v1');
      expect(body.targets.energyKcal).toBeGreaterThan(1200);
      const me = meSchema.parse(
        (await request(http).get('/v1/me').set(authed(s.accessToken)).expect(200)).body,
      );
      expect(me.user.onboardingCompleted).toBe(true);
      expect(me.targets?.energyKcal).toBe(body.targets.energyKcal);
    });

    it('rejects minors with 422 UNDERAGE', async () => {
      const s = await register('minor@example.com');
      const year = Number(today.slice(0, 4)) - 17;
      const res = await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send({ ...validProfile, birthDate: `${year}-01-01` })
        .expect(422);
      expect(res.body.code).toBe('UNDERAGE');
    });

    it('changes a weight-loss goal to maintain when BMI is low', async () => {
      const s = await register('lowbmi@example.com');
      const res = await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send({ ...validProfile, weightKg: 47, heightCm: 170, goal: 'lose', weeklyRateKg: 0.5 })
        .expect(200);
      expect(res.body.profile.goal).toBe('maintain');
      expect(res.body.warnings).toEqual(
        expect.arrayContaining(['LOW_BMI_GOAL_CHANGED_TO_MAINTAIN', 'CONSULT_PROFESSIONAL']),
      );
    });

    it('rejects invalid timezones', async () => {
      const s = await register('tz@example.com');
      await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send({ ...validProfile, timezone: 'Mars/Olympus' })
        .expect(400);
    });
  });

  describe('foods', () => {
    it('searches accent- and order-insensitively, flags synthetic data', async () => {
      const s = await register('f@example.com');
      const res = await request(http)
        .get('/v1/foods?q=COCIDO%20Arróz')
        .set(authed(s.accessToken))
        .expect(200);
      const page = foodPageSchema.parse(res.body);
      expect(page.items.map((i) => i.name)).toEqual(['Arroz blanco cocido']);
      expect(page.items[0]?.source.isSynthetic).toBe(true);
    });

    it('treats LIKE wildcards in queries literally', async () => {
      const s = await register('w@example.com');
      const res = await request(http).get('/v1/foods?q=%25').set(authed(s.accessToken)).expect(200);
      expect(res.body.items).toHaveLength(0);
    });

    it('returns null (unknown) nutrients, not zero', async () => {
      const s = await register('n@example.com');
      const res = await request(http)
        .get(`/v1/foods/${foods.peanuts.id}`)
        .set(authed(s.accessToken))
        .expect(200);
      const food = foodDetailSchema.parse(res.body);
      expect(food.nutrientsPer100g.fiberG).toBeNull();
      expect(food.nutrientsPer100g.energyKcal).toBe(585);
    });

    it('finds by barcode and 404s for unknown barcodes', async () => {
      const s = await register('bc@example.com');
      await request(http)
        .get('/v1/foods/barcode/2000000000015')
        .set(authed(s.accessToken))
        .expect(200);
      const res = await request(http)
        .get('/v1/foods/barcode/2999999999999')
        .set(authed(s.accessToken))
        .expect(404);
      expect(res.body.code).toBe('FOOD_NOT_FOUND');
    });

    it('matches a scanned UPC-A against the stored EAN-13 spelling', async () => {
      const s = await register('upc@example.com');
      const created = await request(http)
        .post('/v1/foods')
        .set(authed(s.accessToken))
        .send({
          name: 'Galletitas de prueba',
          barcode: '0012345678905',
          nutrientsPer100g: { energyKcal: 450 },
        })
        .expect(201);
      const res = await request(http)
        .get('/v1/foods/barcode/012345678905')
        .set(authed(s.accessToken))
        .expect(200);
      expect(res.body.id).toBe(created.body.id);
    });

    it('custom foods are private to their owner and validated', async () => {
      const a = await register('owner@example.com');
      const b = await register('other@example.com');
      const created = await request(http)
        .post('/v1/foods')
        .set(authed(a.accessToken))
        .send({
          name: 'Tarta de la abuela',
          nutrientsPer100g: { energyKcal: 250, proteinG: 8 },
          portions: [{ label: 'Porción', grams: 150 }],
        })
        .expect(201);
      const food = foodDetailSchema.parse(created.body);
      expect(food.source.code).toBe('USER');
      expect(food.nutrientsPer100g.fatG).toBeNull();
      await request(http).get(`/v1/foods/${food.id}`).set(authed(b.accessToken)).expect(404);
      const search = await request(http)
        .get('/v1/foods?q=tarta')
        .set(authed(b.accessToken))
        .expect(200);
      expect(search.body.items).toHaveLength(0);

      const bad = await request(http)
        .post('/v1/foods')
        .set(authed(a.accessToken))
        .send({
          name: 'Imposible',
          nutrientsPer100g: { energyKcal: 100, proteinG: 60, carbsG: 50, sugarG: 1 },
        })
        .expect(400);
      expect(bad.body.code).toBe('VALIDATION_FAILED');
    });
  });

  describe('diary', () => {
    const entry = (overrides: Record<string, unknown> = {}) => ({
      clientId: randomUUID(),
      date: today,
      mealType: 'lunch',
      foodId: foods.rice.id,
      grams: 150,
      ...overrides,
    });

    it('computes nutrients on the backend from portion × quantity', async () => {
      const s = await register('d@example.com');
      const res = await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(entry({ grams: undefined, portionId: foods.rice.portions[0]!.id, quantity: 1.5 }))
        .expect(201);
      const e = diaryEntrySchema.parse(res.body);
      expect(e.grams).toBe(240);
      expect(e.nutrients.energyKcal).toBe(312);
      expect(e.nutrients.proteinG).toBe(6.5); // 2.7 × 2.4 = 6.48
      expect(e.portion?.label).toBe('Taza');
    });

    it('is idempotent by clientId (offline retries)', async () => {
      const s = await register('idem@example.com');
      const body = entry();
      const first = await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(body)
        .expect(201);
      const again = await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(body)
        .expect(200);
      expect(again.body.id).toBe(first.body.id);
      expect(await prisma.diaryEntry.count()).toBe(1);
    });

    it('rejects ambiguous amounts and portions from other foods', async () => {
      const s = await register('amb@example.com');
      await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(entry({ portionId: foods.rice.portions[0]!.id, quantity: 1 }))
        .expect(400);
      const res = await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(
          entry({
            foodId: foods.peanuts.id,
            grams: undefined,
            portionId: foods.rice.portions[0]!.id,
            quantity: 1,
          }),
        )
        .expect(422);
      expect(res.body.code).toBe('PORTION_MISMATCH');
    });

    it('builds a day summary with partial-unknown totals and water', async () => {
      const s = await register('day@example.com');
      await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send(validProfile)
        .expect(200);
      await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(entry({ grams: 100 }))
        .expect(201);
      await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(entry({ foodId: foods.peanuts.id, grams: 30, mealType: 'snack' }))
        .expect(201);
      await request(http)
        .post('/v1/hydration/entries')
        .set(authed(s.accessToken))
        .send({ clientId: randomUUID(), date: today, amountMl: 750 })
        .expect(201);
      const res = await request(http)
        .get(`/v1/diary/days/${today}`)
        .set(authed(s.accessToken))
        .expect(200);
      const day = daySummarySchema.parse(res.body);
      expect(day.totals.energyKcal).toBe(306); // 130 + 175.5 → 305.5 → 306
      expect(day.totals.fiberG).toBe(0.4);
      expect(day.unknown.fiberG).toBe(1);
      expect(day.totals.sugarG).toBe(0.1);
      expect(day.unknown.sugarG).toBe(1);
      expect(day.meals.find((m) => m.mealType === 'snack')?.entries).toHaveLength(1);
      expect(day.water).toMatchObject({ totalMl: 750, targetMl: 1600 });
      expect(day.targets).not.toBeNull();
    });

    it('updates and recomputes, deletes, and isolates users', async () => {
      const a = await register('ua@example.com');
      const b = await register('ub@example.com');
      const created = await request(http)
        .post('/v1/diary/entries')
        .set(authed(a.accessToken))
        .send(entry())
        .expect(201);
      const id = created.body.id as string;

      await request(http)
        .patch(`/v1/diary/entries/${id}`)
        .set(authed(b.accessToken))
        .send({ grams: 10 })
        .expect(404);
      await request(http).delete(`/v1/diary/entries/${id}`).set(authed(b.accessToken)).expect(404);
      const dayB = await request(http)
        .get(`/v1/diary/days/${today}`)
        .set(authed(b.accessToken))
        .expect(200);
      expect(dayB.body.totals.energyKcal).toBe(0);

      const upd = await request(http)
        .patch(`/v1/diary/entries/${id}`)
        .set(authed(a.accessToken))
        .send({ grams: 50, mealType: 'dinner' })
        .expect(200);
      expect(upd.body.nutrients.energyKcal).toBe(65);
      expect(upd.body.mealType).toBe('dinner');

      await request(http).delete(`/v1/diary/entries/${id}`).set(authed(a.accessToken)).expect(204);
      await request(http).delete(`/v1/diary/entries/${id}`).set(authed(a.accessToken)).expect(404);
    });

    it('rejects amounts below storage resolution (would round to 0)', async () => {
      const s = await register('tiny@example.com');
      await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(entry({ grams: 0.001 }))
        .expect(400);
    });

    it('rejects future dates', async () => {
      const s = await register('fut@example.com');
      const res = await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send(entry({ date: '2999-01-01' }))
        .expect(422);
      expect(res.body.code).toBe('DATE_IN_FUTURE');
    });
  });

  describe('weights, progress and account deletion', () => {
    it('upserts one weight per day and reports progress', async () => {
      const s = await register('w2@example.com');
      await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send(validProfile)
        .expect(200);
      await request(http)
        .put(`/v1/weights/${today}`)
        .set(authed(s.accessToken))
        .send({ weightKg: 65.4 })
        .expect(200);
      await request(http)
        .put(`/v1/weights/${today}`)
        .set(authed(s.accessToken))
        .send({ weightKg: 65.1 })
        .expect(200);
      const list = await request(http).get('/v1/weights').set(authed(s.accessToken)).expect(200);
      expect(list.body.items).toEqual([expect.objectContaining({ date: today, weightKg: 65.1 })]);
      await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send({
          clientId: randomUUID(),
          date: today,
          mealType: 'lunch',
          foodId: foods.rice.id,
          grams: 200,
        })
        .expect(201);
      const p = await request(http)
        .get('/v1/progress?days=7')
        .set(authed(s.accessToken))
        .expect(200);
      expect(p.body.days).toHaveLength(7);
      expect(p.body.days.at(-1)).toMatchObject({ date: today, energyKcal: 260 });
    });

    it('deleting the account removes all personal data and invalidates tokens', async () => {
      const s = await register('bye@example.com');
      await request(http)
        .put('/v1/me/profile')
        .set(authed(s.accessToken))
        .send(validProfile)
        .expect(200);
      await request(http)
        .post('/v1/diary/entries')
        .set(authed(s.accessToken))
        .send({
          clientId: randomUUID(),
          date: today,
          mealType: 'lunch',
          foodId: foods.rice.id,
          grams: 100,
        })
        .expect(201);
      await request(http).delete('/v1/me').set(authed(s.accessToken)).expect(204);
      expect(await prisma.user.count()).toBe(0);
      expect(await prisma.diaryEntry.count()).toBe(0);
      expect(await prisma.refreshToken.count()).toBe(0);
      await request(http).get('/v1/me').set(authed(s.accessToken)).expect(401);
      expect(await prisma.food.count()).toBe(2); // public catalog untouched
    });
  });
});
