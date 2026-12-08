import {
  applyEvent,
  candidateUserIds,
  concernsEntitlement,
  isActive,
  preCheck,
  type RevenueCatEvent,
  revenueCatWebhookSchema,
  type SubscriptionState,
  transferIds,
  webhookAuthorized,
} from './revenuecat';

const USER = '0b6f5a2e-3c1d-4e8f-9a7b-1c2d3e4f5a6b';
const T0 = Date.UTC(2026, 11, 1);
const DAY = 24 * 3600 * 1000;
const cfg = { entitlementId: 'premium', environment: 'sandbox' as const };

const ev = (over: Partial<RevenueCatEvent> = {}): RevenueCatEvent => ({
  id: 'evt-1',
  type: 'INITIAL_PURCHASE',
  app_user_id: USER,
  entitlement_ids: ['premium'],
  environment: 'SANDBOX',
  product_id: 'premium_monthly',
  store: 'APP_STORE',
  period_type: 'NORMAL',
  event_timestamp_ms: T0,
  expiration_at_ms: T0 + 30 * DAY,
  ...over,
});

const run = (events: RevenueCatEvent[]) =>
  events.reduce<{ state: SubscriptionState | null; outcomes: string[] }>(
    (acc, e) => {
      const { outcome, next } = applyEvent(acc.state, e);
      return { state: next, outcomes: [...acc.outcomes, outcome] };
    },
    { state: null, outcomes: [] },
  );

describe('RevenueCat webhook (pure)', () => {
  it('authorizes only the exact shared secret, in constant time', () => {
    const secret = 'Bearer s3cr3t-s3cr3t-s3cr3t-s3cr3t-s3cr3t';
    expect(webhookAuthorized(secret, secret)).toBe(true);
    expect(webhookAuthorized(undefined, secret)).toBe(false);
    expect(webhookAuthorized('', secret)).toBe(false);
    expect(webhookAuthorized(`${secret} `, secret)).toBe(false);
    expect(webhookAuthorized(secret.slice(0, -1), secret)).toBe(false);
  });

  it('parses leniently: unknown fields and types pass, required ones are checked', () => {
    const body = { api_version: '1.0', event: { ...ev(), type: 'SOMETHING_NEW', extra: { a: 1 } } };
    expect(revenueCatWebhookSchema.safeParse(body).success).toBe(true);
    const missing: Record<string, unknown> = { ...ev() };
    delete missing.event_timestamp_ms;
    expect(revenueCatWebhookSchema.safeParse({ event: missing }).success).toBe(false);
    expect(revenueCatWebhookSchema.safeParse({}).success).toBe(false);
  });

  it('matches only UUID app user ids (aliases included, anonymous ignored)', () => {
    expect(
      candidateUserIds(
        ev({
          app_user_id: '$RCAnonymousID:abc',
          original_app_user_id: null,
          aliases: ['$RCAnonymousID:abc', USER.toUpperCase()],
        }),
      ),
    ).toEqual([USER]);
    expect(candidateUserIds(ev({ app_user_id: 'not-a-uuid', aliases: null }))).toEqual([]);
    expect(transferIds(['$RCAnonymousID:x', USER, USER])).toEqual([USER]);
  });

  it('ignores other environments and acknowledges TEST events', () => {
    expect(preCheck(ev({ environment: 'PRODUCTION' }), cfg)).toBe('ignored_environment');
    expect(preCheck(ev({ type: 'TEST' }), cfg)).toBe('test');
    expect(preCheck(ev(), cfg)).toBeNull();
    expect(
      preCheck(ev({ environment: 'PRODUCTION' }), { ...cfg, environment: 'production' }),
    ).toBeNull();
  });

  it('only handles the configured entitlement (legacy single field too)', () => {
    expect(concernsEntitlement(ev({ entitlement_ids: ['other'] }), cfg)).toBe(false);
    expect(concernsEntitlement(ev({ entitlement_ids: null, entitlement_id: 'premium' }), cfg)).toBe(
      true,
    );
    expect(concernsEntitlement(ev({ entitlement_ids: undefined }), cfg)).toBe(false);
  });

  it('purchase → renewal → cancellation keeps access until expiration → expiration ends it', () => {
    const { state, outcomes } = run([
      ev(),
      ev({
        id: 'e2',
        type: 'RENEWAL',
        event_timestamp_ms: T0 + 30 * DAY,
        expiration_at_ms: T0 + 60 * DAY,
      }),
      ev({
        id: 'e3',
        type: 'CANCELLATION',
        event_timestamp_ms: T0 + 40 * DAY,
        expiration_at_ms: T0 + 60 * DAY,
      }),
    ]);
    expect(outcomes).toEqual(['applied', 'applied', 'applied']);
    expect(state).toMatchObject({ willRenew: false, expiresAt: new Date(T0 + 60 * DAY) });
    expect(isActive(state, new Date(T0 + 50 * DAY))).toBe(true);
    expect(isActive(state, new Date(T0 + 61 * DAY))).toBe(false);

    const expired = applyEvent(
      state,
      ev({
        id: 'e4',
        type: 'EXPIRATION',
        event_timestamp_ms: T0 + 60 * DAY,
        expiration_at_ms: T0 + 60 * DAY,
      }),
    );
    expect(isActive(expired.next, new Date(T0 + 60 * DAY + 1))).toBe(false);
  });

  it('a refund (cancellation with an earlier expiration) revokes access at once', () => {
    const { state } = run([
      ev(),
      ev({
        id: 'r',
        type: 'CANCELLATION',
        event_timestamp_ms: T0 + DAY,
        expiration_at_ms: T0 + DAY,
      }),
    ]);
    expect(isActive(state, new Date(T0 + DAY + 1))).toBe(false);
  });

  it('out-of-order delivery: a late older EXPIRATION does not undo a newer RENEWAL', () => {
    const { state, outcomes } = run([
      ev({ type: 'RENEWAL', event_timestamp_ms: T0 + 30 * DAY, expiration_at_ms: T0 + 60 * DAY }),
      ev({
        id: 'old',
        type: 'EXPIRATION',
        event_timestamp_ms: T0 + 29 * DAY,
        expiration_at_ms: T0 + 29 * DAY,
      }),
    ]);
    expect(outcomes).toEqual(['applied', 'stale']);
    expect(isActive(state, new Date(T0 + 45 * DAY))).toBe(true);
  });

  it('billing issue keeps access during the grace period and renewal clears the flag', () => {
    const { state } = run([
      ev(),
      ev({
        id: 'b',
        type: 'BILLING_ISSUE',
        event_timestamp_ms: T0 + 30 * DAY,
        expiration_at_ms: T0 + 46 * DAY,
      }),
    ]);
    expect(state).toMatchObject({ billingIssue: true, willRenew: true });
    expect(isActive(state, new Date(T0 + 40 * DAY))).toBe(true);
    const renewed = applyEvent(
      state,
      ev({
        id: 'r',
        type: 'RENEWAL',
        event_timestamp_ms: T0 + 41 * DAY,
        expiration_at_ms: T0 + 71 * DAY,
      }),
    );
    expect(renewed.next).toMatchObject({ billingIssue: false, willRenew: true });
  });

  it('lifetime purchase has no expiry; a renewing grant without expiration is invalid', () => {
    const lifetime = applyEvent(
      null,
      ev({ type: 'NON_RENEWING_PURCHASE', expiration_at_ms: null }),
    );
    expect(lifetime.next).toMatchObject({ expiresAt: null, willRenew: false });
    expect(isActive(lifetime.next, new Date(T0 + 9999 * DAY))).toBe(true);
    expect(applyEvent(null, ev({ expiration_at_ms: null })).outcome).toBe('invalid');
  });

  it('informational and unknown types do not change access', () => {
    const { state } = run([ev()]);
    expect(
      applyEvent(state, ev({ id: 'p', type: 'PRODUCT_CHANGE', event_timestamp_ms: T0 + 1 })),
    ).toEqual({
      outcome: 'recorded',
      next: state,
    });
    expect(
      applyEvent(state, ev({ id: 'x', type: 'FUTURE_TYPE', event_timestamp_ms: T0 + 1 })).outcome,
    ).toBe('ignored_type');
  });
});
