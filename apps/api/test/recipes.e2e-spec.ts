import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { todayIn } from '../src/common/dates';
import { daySummarySchema, diaryEntrySchema } from '../src/modules/diary/diary.schemas';
import { foodDetailSchema, foodPageSchema } from '../src/modules/foods/foods.schemas';
import { recipeDetailSchema, recipeListSchema } from '../src/modules/recipes/recipes.schemas';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, seedFoods, validProfile, validRegister } from './setup-app';

describe('Recipes (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let foods: Awaited<ReturnType<typeof seedFoods>>;
  let token: string;
  const today = todayIn('America/Argentina/Buenos_Aires');

  const register = async (email: string) => {
    const res = await request(http)
      .post('/v1/auth/register')
      .send(validRegister(email))
      .expect(201);
    const t = res.body.accessToken as string;
    await request(http).put('/v1/me/profile').set(auth(t)).send(validProfile).expect(200);
    return t;
  };
  const auth = (t: string) => ({ Authorization: `Bearer ${t}` });

  /** 160 g cooked rice (130 kcal/100 g) + 40 g peanuts (585 kcal/100 g, fiber unknown). */
  const recipeBody = (overrides: Record<string, unknown> = {}) => ({
    name: 'Arroz con maní',
    servings: 2,
    ingredients: [
      { foodId: foods.rice.id, grams: 160 },
      { foodId: foods.peanuts.id, grams: 40 },
    ],
    ...overrides,
  });

  const create = async (t: string, body = recipeBody()) =>
    recipeDetailSchema.parse(
      (await request(http).post('/v1/recipes').set(auth(t)).send(body).expect(201)).body,
    );

  beforeAll(async () => {
    ({ app, prisma } = await createTestApp());
    http = app.getHttpServer();
  });
  beforeEach(async () => {
    await resetDb(prisma);
    foods = await seedFoods(prisma);
    token = await register('cook@example.com');
  });
  afterAll(async () => {
    await app.close();
  });

  it('computes totals, per 100 g and per portion in the backend; unknown propagates', async () => {
    const r = await create(token);
    expect(r.rawWeightG).toBe(200);
    expect(r.finalWeightG).toBe(200);
    expect(r.cookedWeightG).toBeNull();
    expect(r.portion.grams).toBe(100);
    expect(r.portion.label).toBe('Porción (1/2)');
    // 208 + 234 = 442 kcal in 200 g.
    expect(r.totals.energyKcal).toBe(442);
    expect(r.nutrientsPer100g.energyKcal).toBe(221);
    expect(r.nutrientsPerPortion.energyKcal).toBe(221);
    expect(r.nutrientsPerPortion.proteinG).toBe(7); // 13.92 g / 2
    // Peanuts have no fiber data ⇒ fiber is unknown, not a partial sum.
    expect(r.unknown.fiberG).toBe(1);
    expect(r.nutrientsPer100g.fiberG).toBeNull();
    expect(r.totals.fiberG).toBe(0.6); // known part, for transparency
    expect(r.ingredients.map((i) => [i.food.name, i.grams, i.nutrients.energyKcal])).toEqual([
      ['Arroz blanco cocido', 160, 208],
      ['Maní tostado', 40, 234],
    ]);
  });

  it('cooked weight changes density but not energy per serving', async () => {
    const r = await create(token, recipeBody({ cookedWeightG: 300 }));
    expect(r.finalWeightG).toBe(300);
    expect(r.portion.grams).toBe(150);
    expect(r.nutrientsPer100g.energyKcal).toBe(147);
    expect(r.nutrientsPerPortion.energyKcal).toBe(221);
  });

  it('materializes a private derived food that is searchable by its owner only', async () => {
    const r = await create(token);
    const food = foodDetailSchema.parse(
      (await request(http).get(`/v1/foods/${r.foodId}`).set(auth(token)).expect(200)).body,
    );
    expect(food.source.code).toBe('RECIPE');
    expect(food.state).toBe('prepared');
    expect(food.nutrientsPer100g.energyKcal).toBe(221);
    expect(food.defaultPortion?.grams).toBe(100);

    const mine = foodPageSchema.parse(
      (await request(http).get('/v1/foods?q=arroz mani').set(auth(token)).expect(200)).body,
    );
    expect(mine.items[0]?.id).toBe(r.foodId);

    const other = await register('other@example.com');
    const theirs = foodPageSchema.parse(
      (await request(http).get('/v1/foods?q=arroz mani').set(auth(other)).expect(200)).body,
    );
    expect(theirs.items.map((f) => f.id)).not.toContain(r.foodId);
    await request(http).get(`/v1/recipes/${r.id}`).set(auth(other)).expect(404);
    await request(http).put(`/v1/recipes/${r.id}`).set(auth(other)).send(recipeBody()).expect(404);
    await request(http).delete(`/v1/recipes/${r.id}`).set(auth(other)).expect(404);
    await request(http).get(`/v1/foods/${r.foodId}`).set(auth(other)).expect(404);
  });

  it('logs a portion in the diary; editing the recipe keeps the past snapshot', async () => {
    const r = await create(token);
    const entry = diaryEntrySchema.parse(
      (
        await request(http)
          .post('/v1/diary/entries')
          .set(auth(token))
          .send({
            clientId: randomUUID(),
            date: today,
            mealType: 'lunch',
            foodId: r.foodId,
            portionId: r.portion.id,
            quantity: 1,
            origin: 'recipe',
          })
          .expect(201)
      ).body,
    );
    expect(entry.origin).toBe('recipe');
    expect(entry.grams).toBe(100);
    expect(entry.nutrients.energyKcal).toBe(221);
    expect(entry.nutrients.fiberG).toBeNull();

    // Double the peanuts and make 4 servings.
    const updated = recipeDetailSchema.parse(
      (
        await request(http)
          .put(`/v1/recipes/${r.id}`)
          .set(auth(token))
          .send(
            recipeBody({
              name: 'Arroz con mucho maní',
              servings: 4,
              ingredients: [
                { foodId: foods.rice.id, grams: 160 },
                { foodId: foods.peanuts.id, grams: 80 },
              ],
            }),
          )
          .expect(200)
      ).body,
    );
    expect(updated.foodId).toBe(r.foodId);
    expect(updated.portion.id).toBe(r.portion.id);
    expect(updated.portion.label).toBe('Porción (1/4)');
    expect(updated.portion.grams).toBe(60);
    expect(updated.totals.energyKcal).toBe(676); // 208 + 468

    const day = daySummarySchema.parse(
      (await request(http).get(`/v1/diary/days/${today}`).set(auth(token)).expect(200)).body,
    );
    const logged = day.meals.find((m) => m.mealType === 'lunch')!.entries[0]!;
    expect(logged.nutrients.energyKcal).toBe(221);
    expect(logged.grams).toBe(100);
  });

  it('validates ingredients: visibility, nesting, yield and shape', async () => {
    const other = await register('private@example.com');
    const privateFood = await request(http)
      .post('/v1/foods')
      .set(auth(other))
      .send({ name: 'Secreto', nutrientsPer100g: { energyKcal: 100 } })
      .expect(201);
    const notVisible = await request(http)
      .post('/v1/recipes')
      .set(auth(token))
      .send(recipeBody({ ingredients: [{ foodId: privateFood.body.id, grams: 50 }] }))
      .expect(422);
    expect(notVisible.body.code).toBe('INGREDIENT_NOT_FOUND');
    expect(notVisible.body.errors[0].field).toBe('ingredients.0.foodId');

    const r = await create(token);
    const nested = await request(http)
      .post('/v1/recipes')
      .set(auth(token))
      .send(recipeBody({ ingredients: [{ foodId: r.foodId, grams: 100 }] }))
      .expect(422);
    expect(nested.body.code).toBe('NESTED_RECIPE');

    const yieldRes = await request(http)
      .post('/v1/recipes')
      .set(auth(token))
      .send(recipeBody({ cookedWeightG: 10 }))
      .expect(422);
    expect(yieldRes.body.code).toBe('YIELD_OUT_OF_RANGE');

    for (const bad of [
      recipeBody({ servings: 0 }),
      recipeBody({ ingredients: [] }),
      recipeBody({ name: 'x' }),
      recipeBody({ ingredients: [{ foodId: foods.rice.id, grams: 0 }] }),
    ]) {
      await request(http).post('/v1/recipes').set(auth(token)).send(bad).expect(400);
    }
  });

  it('lists recipes with energy per portion', async () => {
    await create(token);
    const list = recipeListSchema.parse(
      (await request(http).get('/v1/recipes').set(auth(token)).expect(200)).body,
    );
    expect(list.items).toHaveLength(1);
    expect(list.items[0]).toMatchObject({
      name: 'Arroz con maní',
      servings: 2,
      portionGrams: 100,
      energyKcalPerPortion: 221,
      ingredientCount: 2,
    });
  });

  it('delete archives the derived food: hidden from search, history intact', async () => {
    const r = await create(token);
    await request(http)
      .post('/v1/diary/entries')
      .set(auth(token))
      .send({
        clientId: randomUUID(),
        date: today,
        mealType: 'dinner',
        foodId: r.foodId,
        grams: 120,
        origin: 'recipe',
      })
      .expect(201);
    await request(http).delete(`/v1/recipes/${r.id}`).set(auth(token)).expect(204);
    await request(http).get(`/v1/recipes/${r.id}`).set(auth(token)).expect(404);

    const search = foodPageSchema.parse(
      (await request(http).get('/v1/foods?q=arroz mani').set(auth(token)).expect(200)).body,
    );
    expect(search.items.map((f) => f.id)).not.toContain(r.foodId);
    await request(http).get(`/v1/foods/${r.foodId}`).set(auth(token)).expect(200);

    const day = daySummarySchema.parse(
      (await request(http).get(`/v1/diary/days/${today}`).set(auth(token)).expect(200)).body,
    );
    expect(day.totals.energyKcal).toBe(265); // 120 g × 2.21 kcal/g
  });

  it('account deletion removes recipes, including those using own foods', async () => {
    const own = await request(http)
      .post('/v1/foods')
      .set(auth(token))
      .send({ name: 'Salsa casera', nutrientsPer100g: { energyKcal: 80 } })
      .expect(201);
    await create(
      token,
      recipeBody({
        ingredients: [
          { foodId: own.body.id, grams: 100 },
          { foodId: foods.rice.id, grams: 100 },
        ],
      }),
    );
    await request(http).delete('/v1/me').set(auth(token)).expect(204);
    expect(await prisma.recipe.count()).toBe(0);
    expect(await prisma.recipeIngredient.count()).toBe(0);
    expect(await prisma.food.count({ where: { ownerId: { not: null } } })).toBe(0);
  });
});
