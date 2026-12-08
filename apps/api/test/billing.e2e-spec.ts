import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import type { App } from 'supertest/types';
import { subscriptionSchema } from '../src/modules/billing/billing.service';
import type { PrismaService } from '../src/prisma/prisma.service';
import { createTestApp, resetDb, validProfile, validRegister } from './setup-app';

const SECRET = 'Bearer test-webhook-secret-test-webhook-secret';
const DAY = 24 * 3600 * 1000;

describe('Billing / RevenueCat webhook (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let http: App;
  let token: string;
  let userId: string;

  const auth = (t: string) => ({ Authorization: `Bearer ${t}` });
  const hook = (event: object, authorization = SECRET) =>
    request(http)
      .post('/v1/billing/revenuecat/webhook')
      .set('Authorization', authorization)
      .send({ api_version: '1.0', event });
  const event = (over: object = {}) => ({
    id: `evt-${Math.random()}`,
    type: 'INITIAL_PURCHASE',
    app_user_id: userId,
    original_app_user_id: userId,
    aliases: [userId],
    entitlement_ids: ['premium'],
    environment: 'SANDBOX',
    product_id: 'premium_monthly',
    store: 'PLAY_STORE',
    period_type: 'NORMAL',
    event_timestamp_ms: Date.now(),
    expiration_at_ms: Date.now() + 30 * DAY,
    ...over,
  });
  const subscription = async (t = token) =>
    subscriptionSchema.parse(
      (await request(http).get('/v1/billing/subscription').set(auth(t)).expect(200)).body,
    );

  beforeAll(async () => {
    ({ app, prisma } = await createTestApp({
      REVENUECAT_WEBHOOK_AUTH: SECRET,
      AI_DAILY_LIMIT_PER_USER: '1',
      AI_DAILY_LIMIT_PER_USER_PREMIUM: '3',
      COACH_DAILY_LIMIT_PER_USER: '1',
      COACH_DAILY_LIMIT_PER_USER_PREMIUM: '2',
    }));
    http = app.getHttpServer();
  });
  beforeEach(async () => {
    await resetDb(prisma);
    const res = await request(http)
      .post('/v1/auth/register')
      .send(validRegister('billing@example.com'))
      .expect(201);
    token = res.body.accessToken;
    userId = res.body.user.id;
    await request(http).put('/v1/me/profile').set(auth(token)).send(validProfile).expect(200);
  });
  afterAll(async () => {
    await app.close();
  });

  it('starts on the free plan with free limits', async () => {
    expect(await subscription()).toEqual({
      plan: 'free',
      premium: null,
      limits: { aiDaily: 1, coachDaily: 1 },
      purchasesEnabled: true,
      environment: 'sandbox',
    });
  });

  it('rejects missing or wrong authorization before reading the body', async () => {
    await request(http).post('/v1/billing/revenuecat/webhook').send({ event: event() }).expect(401);
    await hook(event(), 'Bearer wrong-secret').expect(401);
    await hook(event(), `Bearer ${token}`).expect(401); // a user token is not the webhook secret
    await request(http)
      .post('/v1/billing/revenuecat/webhook')
      .set('Authorization', SECRET)
      .send({ nope: true })
      .expect(400);
    expect(await prisma.billingEvent.count()).toBe(0);
    expect((await subscription()).plan).toBe('free');
  });

  it('purchase grants premium limits; duplicates are processed once; refund revokes', async () => {
    const purchase = event();
    expect((await hook(purchase).expect(200)).body).toEqual({ outcome: 'applied' });
    expect((await hook(purchase).expect(200)).body).toEqual({ outcome: 'duplicate' });
    expect(await prisma.billingEvent.count()).toBe(1);

    const sub = await subscription();
    expect(sub).toMatchObject({
      plan: 'premium',
      limits: { aiDaily: 3, coachDaily: 2 },
      premium: { active: true, willRenew: true, billingIssue: false, store: 'PLAY_STORE' },
    });

    // Premium limits are enforced by the AI and coach quotas.
    for (let i = 0; i < 3; i++) {
      await request(http)
        .post('/v1/ai/meal-analysis')
        .set(auth(token))
        .field('text', 'arroz')
        .expect(200);
    }
    await request(http)
      .post('/v1/ai/meal-analysis')
      .set(auth(token))
      .field('text', 'arroz')
      .expect(429);
    const coach = (
      await request(http)
        .post('/v1/coach/messages')
        .set(auth(token))
        .send({ message: 'Ideas de cena' })
        .expect(200)
    ).body;
    expect(coach.remainingToday).toBe(1);
    expect(
      (await request(http).get('/v1/coach/settings').set(auth(token)).expect(200)).body.dailyLimit,
    ).toBe(2);

    // A refund arrives as a cancellation whose expiration is the refund time.
    const now = Date.now();
    await hook(
      event({ type: 'CANCELLATION', event_timestamp_ms: now + 1000, expiration_at_ms: now - 1 }),
    ).expect(200);
    expect(await subscription()).toMatchObject({
      plan: 'free',
      limits: { aiDaily: 1, coachDaily: 1 },
      premium: { active: false, willRenew: false },
    });
  });

  it('ignores other environments, other entitlements, unknown users and stale events', async () => {
    expect((await hook(event({ environment: 'PRODUCTION' })).expect(200)).body.outcome).toBe(
      'ignored_environment',
    );
    expect((await hook(event({ entitlement_ids: ['other'] })).expect(200)).body.outcome).toBe(
      'ignored_entitlement',
    );
    expect(
      (
        await hook(
          event({ app_user_id: '$RCAnonymousID:x', original_app_user_id: null, aliases: [] }),
        ).expect(200)
      ).body.outcome,
    ).toBe('unknown_user');
    expect((await hook(event({ type: 'TEST' })).expect(200)).body.outcome).toBe('test');
    expect((await subscription()).plan).toBe('free');

    const t = Date.now();
    await hook(
      event({ type: 'RENEWAL', event_timestamp_ms: t, expiration_at_ms: t + 30 * DAY }),
    ).expect(200);
    const late = event({
      type: 'EXPIRATION',
      event_timestamp_ms: t - DAY,
      expiration_at_ms: t - DAY,
    });
    expect((await hook(late).expect(200)).body.outcome).toBe('stale');
    expect((await subscription()).plan).toBe('premium');
    // Every event is recorded (metadata only) for audit.
    const outcomes = (await prisma.billingEvent.findMany({ orderBy: { receivedAt: 'asc' } })).map(
      (e) => e.outcome,
    );
    expect(outcomes).toEqual([
      'ignored_environment',
      'ignored_entitlement',
      'unknown_user',
      'test',
      'applied',
      'stale',
    ]);
  });

  it('transfer revokes access from the previous owner', async () => {
    await hook(event()).expect(200);
    const other = await request(http)
      .post('/v1/auth/register')
      .send(validRegister('new-owner@example.com'))
      .expect(201);
    const res = await hook({
      id: 'transfer-1',
      type: 'TRANSFER',
      environment: 'SANDBOX',
      event_timestamp_ms: Date.now() + 1000,
      transferred_from: [userId],
      transferred_to: [other.body.user.id],
    }).expect(200);
    expect(res.body.outcome).toBe('applied');
    expect((await subscription()).plan).toBe('free');
  });

  it('account deletion removes the subscription and its events', async () => {
    await hook(event()).expect(200);
    await request(http).delete('/v1/me').set(auth(token)).expect(204);
    expect(await prisma.subscription.count()).toBe(0);
    expect(await prisma.billingEvent.count()).toBe(0);
  });

  it('is disabled (503) when no webhook secret is configured', async () => {
    const plain = await createTestApp();
    try {
      await request(plain.app.getHttpServer())
        .post('/v1/billing/revenuecat/webhook')
        .set('Authorization', SECRET)
        .send({ event: event() })
        .expect(503);
    } finally {
      await plain.app.close();
    }
  });
});
