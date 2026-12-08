import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { addDays, todayIn } from '../src/common/dates';
import { daySummarySchema } from '../src/modules/diary/diary.schemas';
import {
  planEntrySchema,
  planLogResultSchema,
  planRangeSchema,
} from '../src/modules/plan/plan.schemas';
import { recipeDetailSchema } from '../src/modules/recipes/recipes.schemas';
import { shoppingListSchema } from '../src/modules/shopping/shopping.schemas';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, seedFoods, validProfile, validRegister } from './setup-app';

describe('Meal plan (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let foods: Awaited<ReturnType<typeof seedFoods>>;
  let token: string;
  const today = todayIn('America/Argentina/Buenos_Aires');
  const tomorrow = addDays(today, 1);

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
  const put = (id: string, body: Record<string, unknown>, t = token) =>
    request(http).put(`/v1/plan/entries/${id}`).set(auth(t)).send(body);
  const range = async (from = today, days = 7, t = token) =>
    planRangeSchema.parse(
      (await request(http).get(`/v1/plan?from=${from}&days=${days}`).set(auth(t)).expect(200)).body,
    );
  const createRecipe = async () =>
    recipeDetailSchema.parse(
      (
        await request(http)
          .post('/v1/recipes')
          .set(auth(token))
          .send({
            name: 'Arroz con maní',
            servings: 2,
            ingredients: [
              { foodId: foods.rice.id, grams: 160 },
              { foodId: foods.peanuts.id, grams: 40 },
            ],
          })
          .expect(201)
      ).body,
    );

  beforeAll(async () => {
    ({ app, prisma } = await createTestApp());
    http = app.getHttpServer();
  });
  beforeEach(async () => {
    await resetDb(prisma);
    foods = await seedFoods(prisma);
    token = await register('planner@example.com');
  });
  afterAll(async () => {
    await app.close();
  });

  it('requires authentication', async () => {
    await request(http).get(`/v1/plan?from=${today}`).expect(401);
  });

  it('upserts by device id and computes grams and nutrients in the backend', async () => {
    const id = randomUUID();
    const body = { date: tomorrow, mealType: 'lunch', foodId: foods.rice.id, grams: 240 };
    const created = planEntrySchema.parse((await put(id, body).expect(200)).body);
    expect(created).toMatchObject({ id, date: tomorrow, mealType: 'lunch', grams: 240 });
    expect(created.nutrients.energyKcal).toBe(312); // 130 kcal/100 g
    expect(created.diaryEntryId).toBeNull();
    await put(id, body).expect(200); // replay

    const updated = planEntrySchema.parse(
      (await put(id, { ...body, mealType: 'dinner', grams: 100 }).expect(200)).body,
    );
    expect(updated).toMatchObject({ mealType: 'dinner', grams: 100 });

    const plan = await range(today, 3);
    expect(plan.from).toBe(today);
    expect(plan.to).toBe(addDays(today, 2));
    expect(plan.days.map((d) => d.date)).toEqual([today, tomorrow, addDays(today, 2)]);
    expect(plan.days[0]!.entries).toEqual([]);
    expect(plan.days[0]!.totals.energyKcal).toBe(0);
    expect(plan.days[1]!.entries.map((e) => e.id)).toEqual([id]);
    expect(plan.days[1]!.totals.energyKcal).toBe(130);
    expect(plan.targets).not.toBeNull();
  });

  it('portion amounts follow later recipe edits; entries sort by meal', async () => {
    const recipe = await createRecipe();
    const id = randomUUID();
    await put(id, {
      date: tomorrow,
      mealType: 'dinner',
      foodId: recipe.foodId,
      portionId: recipe.portion.id,
      quantity: 1.5,
    }).expect(200);
    await put(randomUUID(), {
      date: tomorrow,
      mealType: 'breakfast',
      foodId: foods.rice.id,
      grams: 50,
    }).expect(200);
    let day = (await range(tomorrow, 1)).days[0]!;
    expect(day.entries.map((e) => e.mealType)).toEqual(['breakfast', 'dinner']);
    expect(day.entries[1]).toMatchObject({ grams: 150, quantity: 1.5 });
    expect(day.entries[1]!.portion?.label).toBe('Porción (1/2)');

    // Recipe now makes 4 servings ⇒ portion is 50 g ⇒ 1.5 portions = 75 g.
    await request(http)
      .put(`/v1/recipes/${recipe.id}`)
      .set(auth(token))
      .send({
        name: 'Arroz con maní',
        servings: 4,
        ingredients: [
          { foodId: foods.rice.id, grams: 160 },
          { foodId: foods.peanuts.id, grams: 40 },
        ],
      })
      .expect(200);
    day = (await range(tomorrow, 1)).days[0]!;
    expect(day.entries[1]!.grams).toBe(75);
  });

  it('validates amount, food, portion and the planning window', async () => {
    const base = { date: tomorrow, mealType: 'lunch', foodId: foods.rice.id };
    expect((await put(randomUUID(), base).expect(400)).body.code).toBe('VALIDATION_FAILED');
    await put(randomUUID(), { ...base, grams: 10, portionId: randomUUID(), quantity: 1 }).expect(
      400,
    );
    await put(randomUUID(), { ...base, portionId: randomUUID() }).expect(400);
    expect(
      (await put(randomUUID(), { ...base, foodId: randomUUID(), grams: 10 }).expect(422)).body.code,
    ).toBe('FOOD_NOT_FOUND');
    expect(
      (await put(randomUUID(), { ...base, portionId: randomUUID(), quantity: 1 }).expect(422)).body
        .code,
    ).toBe('PORTION_MISMATCH');
    expect(
      (await put(randomUUID(), { ...base, date: addDays(today, 121), grams: 10 }).expect(422)).body
        .code,
    ).toBe('DATE_OUT_OF_RANGE');
    await request(http).get(`/v1/plan?from=${today}&days=15`).set(auth(token)).expect(400);
  });

  it('rejects archived (deleted) recipes', async () => {
    const recipe = await createRecipe();
    await request(http).delete(`/v1/recipes/${recipe.id}`).set(auth(token)).expect(204);
    const res = await put(randomUUID(), {
      date: tomorrow,
      mealType: 'lunch',
      foodId: recipe.foodId,
      grams: 100,
    }).expect(422);
    expect(res.body.code).toBe('FOOD_NOT_FOUND');
  });

  it('isolates users', async () => {
    const id = randomUUID();
    await put(id, { date: tomorrow, mealType: 'lunch', foodId: foods.rice.id, grams: 10 }).expect(
      200,
    );
    const other = await register('other@example.com');
    const res = await put(
      id,
      { date: tomorrow, mealType: 'lunch', foodId: foods.rice.id, grams: 99 },
      other,
    ).expect(404);
    expect(res.body.code).toBe('PLAN_ENTRY_NOT_FOUND');
    await request(http).delete(`/v1/plan/entries/${id}`).set(auth(other)).expect(204);
    await request(http).post(`/v1/plan/entries/${id}/log`).set(auth(other)).expect(404);
    expect((await range(tomorrow, 1, other)).days[0]!.entries).toEqual([]);
    expect((await range(tomorrow, 1)).days[0]!.entries).toHaveLength(1);
  });

  it('logs to the diary once (origin plan) and only for loggable dates', async () => {
    const id = randomUUID();
    await put(id, { date: today, mealType: 'lunch', foodId: foods.rice.id, grams: 240 }).expect(
      200,
    );
    const first = planLogResultSchema.parse(
      (await request(http).post(`/v1/plan/entries/${id}/log`).set(auth(token)).expect(201)).body,
    );
    expect(first.diaryEntry).toMatchObject({ clientId: id, origin: 'plan', grams: 240 });
    expect(first.entry.diaryEntryId).toBe(first.diaryEntry.id);
    const again = planLogResultSchema.parse(
      (await request(http).post(`/v1/plan/entries/${id}/log`).set(auth(token)).expect(200)).body,
    );
    expect(again.diaryEntry.id).toBe(first.diaryEntry.id);

    const day = daySummarySchema.parse(
      (await request(http).get(`/v1/diary/days/${today}`).set(auth(token)).expect(200)).body,
    );
    expect(day.totals.energyKcal).toBe(312);
    expect((await range(today, 1)).days[0]!.entries[0]!.diaryEntryId).toBe(first.diaryEntry.id);

    // Deleting the plan item keeps what was eaten.
    await request(http).delete(`/v1/plan/entries/${id}`).set(auth(token)).expect(204);
    await request(http).get(`/v1/diary/days/${today}`).set(auth(token)).expect(200);
    expect(await prisma.diaryEntry.count()).toBe(1);

    const future = randomUUID();
    await put(future, {
      date: addDays(today, 5),
      mealType: 'lunch',
      foodId: foods.rice.id,
      grams: 10,
    }).expect(200);
    const res = await request(http)
      .post(`/v1/plan/entries/${future}/log`)
      .set(auth(token))
      .expect(422);
    expect(res.body.code).toBe('DATE_IN_FUTURE');
  });

  it('builds the shopping list from not-yet-logged items, once per request', async () => {
    const recipe = await createRecipe();
    const eaten = randomUUID();
    await put(eaten, { date: today, mealType: 'lunch', foodId: foods.rice.id, grams: 500 }).expect(
      200,
    );
    await request(http).post(`/v1/plan/entries/${eaten}/log`).set(auth(token)).expect(201);
    // Two portions of the recipe (= whole 200 g batch) + 100 g of plain rice.
    await put(randomUUID(), {
      date: tomorrow,
      mealType: 'dinner',
      foodId: recipe.foodId,
      portionId: recipe.portion.id,
      quantity: 2,
    }).expect(200);
    await put(randomUUID(), {
      date: tomorrow,
      mealType: 'lunch',
      foodId: foods.rice.id,
      grams: 100,
    }).expect(200);

    const body = { requestId: randomUUID(), from: today, days: 7 };
    const items = shoppingListSchema.parse(
      (await request(http).post('/v1/plan/shopping-list').set(auth(token)).send(body).expect(200))
        .body,
    ).items;
    const byFood = new Map(items.map((i) => [i.foodId, i]));
    expect(byFood.get(foods.rice.id)?.grams).toBe(260); // 160 + 100 (logged 500 g excluded)
    expect(byFood.get(foods.peanuts.id)?.grams).toBe(40);
    expect(byFood.has(recipe.foodId)).toBe(false);
    expect(byFood.get(foods.rice.id)?.label).toBe('Arroz blanco cocido');

    await request(http).post('/v1/plan/shopping-list').set(auth(token)).send(body).expect(200);
    expect(await prisma.shoppingItem.count()).toBe(2);

    const empty = await request(http)
      .post('/v1/plan/shopping-list')
      .set(auth(token))
      .send({ requestId: randomUUID(), from: addDays(today, 30), days: 7 })
      .expect(422);
    expect(empty.body.code).toBe('PLAN_EMPTY');
  });

  it('deleting the account removes the plan', async () => {
    const recipe = await createRecipe();
    await put(randomUUID(), {
      date: tomorrow,
      mealType: 'lunch',
      foodId: recipe.foodId,
      portionId: recipe.portion.id,
      quantity: 1,
    }).expect(200);
    await request(http).delete('/v1/me').set(auth(token)).expect(204);
    expect(await prisma.planEntry.count()).toBe(0);
  });
});
