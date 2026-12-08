import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { addDays, todayIn } from '../src/common/dates';
import { habitSettingSchema, habitWeekSchema } from '../src/modules/habits/habits.schemas';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, seedFoods, validProfile, validRegister } from './setup-app';

describe('Habits (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let foods: Awaited<ReturnType<typeof seedFoods>>;
  let token: string;
  const today = todayIn('America/Argentina/Buenos_Aires');
  const yesterday = addDays(today, -1);
  const from = addDays(today, -2); // two past days, today, four upcoming

  const auth = (t: string) => ({ Authorization: `Bearer ${t}` });
  const register = async (email: string, withProfile = true) => {
    const res = await request(http)
      .post('/v1/auth/register')
      .send(validRegister(email))
      .expect(201);
    const t = res.body.accessToken as string;
    if (withProfile) {
      await request(http).put('/v1/me/profile').set(auth(t)).send(validProfile).expect(200);
    }
    return t;
  };
  const week = async (t = token) =>
    habitWeekSchema.parse(
      (await request(http).get(`/v1/habits?from=${from}`).set(auth(t)).expect(200)).body,
    );
  const habit = async (kind: string, t = token) =>
    (await week(t)).habits.find((h) => h.kind === kind)!;
  const statuses = async (kind: string) => (await habit(kind)).days.map((d) => d.status);
  const log = (date: string, foodId: string, grams: number) =>
    request(http)
      .post('/v1/diary/entries')
      .set(auth(token))
      .send({ clientId: randomUUID(), date, mealType: 'lunch', foodId, grams })
      .expect(201);

  beforeAll(async () => {
    ({ app, prisma } = await createTestApp());
    http = app.getHttpServer();
  });
  beforeEach(async () => {
    await resetDb(prisma);
    foods = await seedFoods(prisma);
    token = await register('habits@example.com');
  });
  afterAll(async () => {
    await app.close();
  });

  it('lists the whole catalog, inactive by default, with gentle default targets', async () => {
    const w = await week();
    expect(w.from).toBe(from);
    expect(w.to).toBe(addDays(from, 6));
    expect(w.today).toBe(today);
    expect(w.habits.map((h) => [h.kind, h.mode, h.active, h.targetDays])).toEqual([
      ['log_day', 'auto', false, 5],
      ['water', 'auto', false, 4],
      ['fiber', 'auto', false, 3],
      ['vegetables', 'manual', false, 4],
      ['movement', 'manual', false, 3],
    ]);
    expect(w.habits.every((h) => h.available)).toBe(true);
  });

  it('configures habits idempotently', async () => {
    const body = { active: true, targetDays: 3 };
    const set = habitSettingSchema.parse(
      (await request(http).put('/v1/habits/water').set(auth(token)).send(body).expect(200)).body,
    );
    expect(set).toEqual({ kind: 'water', active: true, targetDays: 3 });
    await request(http).put('/v1/habits/water').set(auth(token)).send(body).expect(200);
    expect(await habit('water')).toMatchObject({ active: true, targetDays: 3 });
    await request(http)
      .put('/v1/habits/water')
      .set(auth(token))
      .send({ active: true, targetDays: 8 })
      .expect(400);
    await request(http).put('/v1/habits/under_calories').set(auth(token)).send(body).expect(400);
  });

  it('derives log, water and fiber from the diary; missing fiber data is unknown', async () => {
    await prisma.targets.update({
      where: { userId: (await prisma.user.findFirstOrThrow()).id },
      data: { fiberG: 1 },
    });
    // Yesterday: 300 g rice ⇒ 1.2 g fiber (target 1 g) ⇒ done.
    await log(yesterday, foods.rice.id, 300);
    // Today: 100 g rice (0.4 g) + peanuts without fiber data ⇒ unknown.
    await log(today, foods.rice.id, 100);
    await log(today, foods.peanuts.id, 30);
    const targetMl = (await prisma.targets.findFirstOrThrow()).waterMl;
    await request(http)
      .post('/v1/hydration/entries')
      .set(auth(token))
      .send({ clientId: randomUUID(), date: today, amountMl: targetMl })
      .expect(201);

    expect(await statuses('log_day')).toEqual([
      'not_done',
      'done',
      'done',
      'upcoming',
      'upcoming',
      'upcoming',
      'upcoming',
    ]);
    expect((await statuses('water')).slice(0, 3)).toEqual(['not_done', 'not_done', 'done']);
    expect((await statuses('fiber')).slice(0, 3)).toEqual(['not_done', 'done', 'no_data']);
    const logDay = await habit('log_day');
    expect(logDay.doneCount).toBe(2);
    expect(logDay.reached).toBe(false);
  });

  it('manual check-ins are idempotent, only for manual habits and not in the future', async () => {
    const path = (kind: string, date: string) => `/v1/habits/${kind}/checkins/${date}`;
    await request(http).put(path('vegetables', today)).set(auth(token)).expect(204);
    await request(http).put(path('vegetables', today)).set(auth(token)).expect(204);
    await request(http).put(path('vegetables', yesterday)).set(auth(token)).expect(204);
    expect((await statuses('vegetables')).slice(0, 3)).toEqual(['not_done', 'done', 'done']);

    await request(http).delete(path('vegetables', today)).set(auth(token)).expect(204);
    await request(http).delete(path('vegetables', today)).set(auth(token)).expect(204);
    expect((await statuses('vegetables'))[2]).toBe('pending');

    expect(
      (await request(http).put(path('water', today)).set(auth(token)).expect(422)).body.code,
    ).toBe('HABIT_NOT_MANUAL');
    expect(
      (
        await request(http)
          .put(path('movement', addDays(today, 3)))
          .set(auth(token))
          .expect(422)
      ).body.code,
    ).toBe('DATE_IN_FUTURE');
    expect(
      (
        await request(http)
          .put(path('movement', addDays(today, -40)))
          .set(auth(token))
          .expect(422)
      ).body.code,
    ).toBe('DATE_OUT_OF_RANGE');
  });

  it('weekly goal is reached with N of 7 days; nothing carries over', async () => {
    await request(http)
      .put('/v1/habits/movement')
      .set(auth(token))
      .send({ active: true, targetDays: 2 })
      .expect(200);
    for (const d of [from, yesterday]) {
      await request(http).put(`/v1/habits/movement/checkins/${d}`).set(auth(token)).expect(204);
    }
    expect(await habit('movement')).toMatchObject({ doneCount: 2, reached: true });
    const next = habitWeekSchema.parse(
      (
        await request(http)
          .get(`/v1/habits?from=${addDays(from, 7)}`)
          .set(auth(token))
          .expect(200)
      ).body,
    );
    expect(next.habits.find((h) => h.kind === 'movement')).toMatchObject({
      doneCount: 0,
      reached: false,
    });
  });

  it('water and fiber are unavailable without a profile target', async () => {
    const t = await register('noprofile@example.com', false);
    const w = await week(t);
    expect(w.habits.filter((h) => !h.available).map((h) => h.kind)).toEqual(['water', 'fiber']);
    expect(w.habits.find((h) => h.kind === 'water')!.days[2]!.status).toBe('no_data');
    const res = await request(http)
      .put('/v1/habits/water')
      .set(auth(t))
      .send({ active: true, targetDays: 3 })
      .expect(422);
    expect(res.body.code).toBe('HABIT_UNAVAILABLE');
  });

  it('isolates users and is removed with the account', async () => {
    await request(http).put(`/v1/habits/vegetables/checkins/${today}`).set(auth(token)).expect(204);
    await request(http)
      .put('/v1/habits/vegetables')
      .set(auth(token))
      .send({ active: true, targetDays: 4 })
      .expect(200);
    const other = await register('other@example.com');
    expect((await habit('vegetables', other)).doneCount).toBe(0);
    expect((await habit('vegetables', other)).active).toBe(false);
    await request(http).delete('/v1/me').set(auth(token)).expect(204);
    expect(await prisma.habitCheckin.count()).toBe(0);
    expect(await prisma.habitSetting.count()).toBe(0);
  });
});
