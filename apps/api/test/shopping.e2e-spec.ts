import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { recipeDetailSchema } from '../src/modules/recipes/recipes.schemas';
import { shoppingItemSchema, shoppingListSchema } from '../src/modules/shopping/shopping.schemas';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, seedFoods, validProfile, validRegister } from './setup-app';

describe('Shopping list (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let foods: Awaited<ReturnType<typeof seedFoods>>;
  let token: string;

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
  const list = async (t = token) =>
    shoppingListSchema.parse(
      (await request(http).get('/v1/shopping-list').set(auth(t)).expect(200)).body,
    ).items;
  const put = (id: string, body: Record<string, unknown>, t = token) =>
    request(http).put(`/v1/shopping-list/items/${id}`).set(auth(t)).send(body);
  const recipe = async (servings = 2) =>
    recipeDetailSchema.parse(
      (
        await request(http)
          .post('/v1/recipes')
          .set(auth(token))
          .send({
            name: 'Arroz con maní',
            servings,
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
    token = await register('shopper@example.com');
  });
  afterAll(async () => {
    await app.close();
  });

  it('requires authentication', async () => {
    await request(http).get('/v1/shopping-list').expect(401);
  });

  it('upserts by device id: create, replay and update are idempotent', async () => {
    const id = randomUUID();
    const body = { label: '  Yerba  ', foodId: null, grams: null, checked: false };
    const created = shoppingItemSchema.parse((await put(id, body).expect(200)).body);
    expect(created).toMatchObject({ id, label: 'Yerba', grams: null, checked: false });
    await put(id, body).expect(200); // offline replay
    expect(await list()).toHaveLength(1);

    const updated = shoppingItemSchema.parse(
      (await put(id, { ...body, checked: true, grams: 500 }).expect(200)).body,
    );
    expect(updated).toMatchObject({ checked: true, grams: 500 });
    expect(updated.createdAt).toBe(created.createdAt);
  });

  it('orders pending items first and validates input', async () => {
    const a = randomUUID();
    const b = randomUUID();
    await put(a, { label: 'Pan', checked: true }).expect(200);
    await put(b, { label: 'Leche' }).expect(200);
    expect((await list()).map((i) => i.label)).toEqual(['Leche', 'Pan']);

    const bad = await put(randomUUID(), { label: '', grams: -1 }).expect(400);
    expect(bad.body.code).toBe('VALIDATION_FAILED');
    await put('not-a-uuid', { label: 'x' }).expect(400);
    const unknownFood = await put(randomUUID(), { label: 'x', foodId: randomUUID() }).expect(422);
    expect(unknownFood.body.code).toBe('FOOD_NOT_FOUND');
  });

  it('isolates users: foreign ids are not found and deletes are no-ops', async () => {
    const id = randomUUID();
    await put(id, { label: 'Café', foodId: foods.rice.id }).expect(200);
    const other = await register('other@example.com');
    const res = await put(id, { label: 'hijack' }, other).expect(404);
    expect(res.body.code).toBe('ITEM_NOT_FOUND');
    await request(http).delete(`/v1/shopping-list/items/${id}`).set(auth(other)).expect(204);
    expect(await list(other)).toEqual([]);
    expect((await list()).map((i) => i.label)).toEqual(['Café']);

    await request(http).delete(`/v1/shopping-list/items/${id}`).set(auth(token)).expect(204);
    await request(http).delete(`/v1/shopping-list/items/${id}`).set(auth(token)).expect(204);
    expect(await list()).toEqual([]);
  });

  it('adds recipe ingredients scaled by servings, merging into pending items, once per request', async () => {
    const r = await recipe(2);
    // A pending rice item (100 g) gets merged; a checked peanut item does not.
    const riceItem = randomUUID();
    await put(riceItem, { label: 'Arroz', foodId: foods.rice.id, grams: 100 }).expect(200);
    await put(randomUUID(), {
      label: 'Maní',
      foodId: foods.peanuts.id,
      grams: 10,
      checked: true,
    }).expect(200);

    const body = { requestId: randomUUID(), recipes: [{ recipeId: r.id, servings: 3 }] };
    const first = shoppingListSchema.parse(
      (
        await request(http)
          .post('/v1/shopping-list/from-recipes')
          .set(auth(token))
          .send(body)
          .expect(200)
      ).body,
    ).items;
    // Factor 3/2: rice 160→240 (+100 existing), peanuts 40→60 as a new item.
    expect(first.map((i) => [i.label, i.grams, i.checked])).toEqual([
      ['Arroz', 340, false],
      ['Maní tostado', 60, false],
      ['Maní', 10, true],
    ]);
    expect(first[0]!.id).toBe(riceItem);

    // Retried request (e.g. lost response) is applied once.
    await request(http)
      .post('/v1/shopping-list/from-recipes')
      .set(auth(token))
      .send(body)
      .expect(200);
    expect((await list()).map((i) => i.grams)).toEqual([340, 60, 10]);
  });

  it('keeps an unknown amount unknown and rejects foreign recipes', async () => {
    const r = await recipe(2);
    await put(randomUUID(), { label: 'Arroz', foodId: foods.rice.id }).expect(200);
    await request(http)
      .post('/v1/shopping-list/from-recipes')
      .set(auth(token))
      .send({ requestId: randomUUID(), recipes: [{ recipeId: r.id, servings: 2 }] })
      .expect(200);
    const items = await list();
    expect(items.find((i) => i.foodId === foods.rice.id)!.grams).toBeNull();

    const other = await register('other@example.com');
    const res = await request(http)
      .post('/v1/shopping-list/from-recipes')
      .set(auth(other))
      .send({ requestId: randomUUID(), recipes: [{ recipeId: r.id, servings: 1 }] })
      .expect(404);
    expect(res.body.code).toBe('RECIPE_NOT_FOUND');
    expect(res.body.errors[0].field).toBe('recipes.0.recipeId');
  });

  it('deleting the account removes the list', async () => {
    const r = await recipe(2);
    await request(http)
      .post('/v1/shopping-list/from-recipes')
      .set(auth(token))
      .send({ requestId: randomUUID(), recipes: [{ recipeId: r.id, servings: 2 }] })
      .expect(200);
    await request(http).delete('/v1/me').set(auth(token)).expect(204);
    expect(await prisma.shoppingItem.count()).toBe(0);
    expect(await prisma.shoppingRequest.count()).toBe(0);
  });
});
