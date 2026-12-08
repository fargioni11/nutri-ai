import { createHash, timingSafeEqual } from 'node:crypto';
import { z } from 'zod';

/**
 * RevenueCat webhook handling (ADR-0015). Pure functions only: parsing,
 * authorization check and the state transition for one event.
 *
 * The payload shape follows RevenueCat's documented webhook format
 * (`{ api_version, event: {...} }`). It is parsed leniently: unknown fields
 * pass, unknown event types are recorded and ignored, never rejected.
 */

const ms = z.number().int().nonnegative().nullable().optional();
const strList = z.array(z.string()).nullable().optional();

export const revenueCatEventSchema = z
  .object({
    id: z.string().min(1).max(200),
    type: z.string().min(1).max(64),
    app_user_id: z.string().max(200).nullable().optional(),
    original_app_user_id: z.string().max(200).nullable().optional(),
    aliases: strList,
    entitlement_ids: strList,
    /** Legacy single-entitlement field of older payloads. */
    entitlement_id: z.string().nullable().optional(),
    product_id: z.string().max(200).nullable().optional(),
    store: z.string().max(64).nullable().optional(),
    environment: z.string().max(32),
    period_type: z.string().max(32).nullable().optional(),
    expiration_at_ms: ms,
    event_timestamp_ms: z.number().int().nonnegative(),
    transferred_from: strList,
    transferred_to: strList,
  })
  .passthrough();

export const revenueCatWebhookSchema = z
  .object({ api_version: z.string().optional(), event: revenueCatEventSchema })
  .passthrough();

export type RevenueCatEvent = z.infer<typeof revenueCatEventSchema>;

/** Constant-time comparison of the `Authorization` header with the configured value. */
export function webhookAuthorized(header: string | undefined, expected: string): boolean {
  if (!header) return false;
  const a = createHash('sha256').update(header).digest();
  const b = createHash('sha256').update(expected).digest();
  return timingSafeEqual(a, b);
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * The app logs in to RevenueCat with our user id, so only UUID-shaped ids can
 * match an account; anonymous RevenueCat ids are ignored.
 */
export function candidateUserIds(event: RevenueCatEvent): string[] {
  const ids = [event.app_user_id, event.original_app_user_id, ...(event.aliases ?? [])];
  return [...new Set(ids.filter((id): id is string => !!id && UUID.test(id)))].map((id) =>
    id.toLowerCase(),
  );
}

export const transferIds = (ids: string[] | null | undefined): string[] => [
  ...new Set((ids ?? []).filter((id) => UUID.test(id)).map((id) => id.toLowerCase())),
];

export interface SubscriptionState {
  productId: string | null;
  store: string | null;
  periodType: string | null;
  /** `null` = no expiry (lifetime non-renewing purchase). */
  expiresAt: Date | null;
  willRenew: boolean;
  billingIssue: boolean;
  lastEventAt: Date;
}

export type EventOutcome =
  | 'applied'
  | 'recorded'
  | 'test'
  | 'ignored_environment'
  | 'ignored_entitlement'
  | 'ignored_type'
  | 'stale'
  | 'unknown_user'
  | 'invalid';

export interface BillingConfig {
  entitlementId: string;
  /** `sandbox` or `production`: events of the other environment are ignored. */
  environment: 'sandbox' | 'production';
}

/** Event types that start or extend access until `expiration_at_ms`. */
const GRANTS = new Set([
  'INITIAL_PURCHASE',
  'RENEWAL',
  'UNCANCELLATION',
  'NON_RENEWING_PURCHASE',
  'SUBSCRIPTION_EXTENDED',
  'TEMPORARY_ENTITLEMENT_GRANT',
  'REFUND_REVERSED',
]);
/** Informational: recorded, no change of access. */
const RECORDED = new Set(['PRODUCT_CHANGE', 'SUBSCRIPTION_PAUSED', 'INVOICE_ISSUANCE']);
const NO_RENEW = new Set(['NON_RENEWING_PURCHASE', 'TEMPORARY_ENTITLEMENT_GRANT']);

/** Events that only concern the environment/sender, not one entitlement. */
export function preCheck(event: RevenueCatEvent, cfg: BillingConfig): EventOutcome | null {
  if (event.environment.toLowerCase() !== cfg.environment) return 'ignored_environment';
  if (event.type === 'TEST') return 'test';
  return null;
}

export function concernsEntitlement(event: RevenueCatEvent, cfg: BillingConfig): boolean {
  const ids = event.entitlement_ids ?? (event.entitlement_id ? [event.entitlement_id] : []);
  return ids.includes(cfg.entitlementId);
}

/**
 * Next subscription state for one event of the configured entitlement.
 * Events older than the last applied one are `stale` (RevenueCat may deliver
 * out of order or retry), so a late EXPIRATION never undoes a RENEWAL.
 */
export function applyEvent(
  current: SubscriptionState | null,
  event: RevenueCatEvent,
): { outcome: EventOutcome; next: SubscriptionState | null } {
  const eventAt = new Date(event.event_timestamp_ms);
  if (current && eventAt < current.lastEventAt) return { outcome: 'stale', next: current };
  const expiration =
    event.expiration_at_ms === null || event.expiration_at_ms === undefined
      ? null
      : new Date(event.expiration_at_ms);
  const base: SubscriptionState = current ?? {
    productId: null,
    store: null,
    periodType: null,
    expiresAt: eventAt,
    willRenew: false,
    billingIssue: false,
    lastEventAt: eventAt,
  };
  const details = {
    productId: event.product_id ?? base.productId,
    store: event.store ?? base.store,
    periodType: event.period_type ?? base.periodType,
    lastEventAt: eventAt,
  };

  if (GRANTS.has(event.type)) {
    // Only a non-renewing purchase may legitimately have no expiry (lifetime).
    if (expiration === null && event.type !== 'NON_RENEWING_PURCHASE') {
      return { outcome: 'invalid', next: current };
    }
    return {
      outcome: 'applied',
      next: {
        ...details,
        expiresAt: expiration,
        willRenew: !NO_RENEW.has(event.type),
        billingIssue: false,
      },
    };
  }
  switch (event.type) {
    case 'CANCELLATION':
      // Access continues until expiration; a refund moves the expiration to its time.
      return {
        outcome: 'applied',
        next: { ...base, ...details, expiresAt: expiration ?? base.expiresAt, willRenew: false },
      };
    case 'EXPIRATION':
      return {
        outcome: 'applied',
        next: { ...base, ...details, expiresAt: expiration ?? eventAt, willRenew: false },
      };
    case 'BILLING_ISSUE':
      // Grace period: access lasts while the expiration is in the future.
      return {
        outcome: 'applied',
        next: { ...base, ...details, expiresAt: expiration ?? base.expiresAt, billingIssue: true },
      };
  }
  if (RECORDED.has(event.type)) return { outcome: 'recorded', next: current };
  return { outcome: 'ignored_type', next: current };
}

export const isActive = (s: SubscriptionState | null, now: Date): boolean =>
  !!s && (s.expiresAt === null || s.expiresAt > now);
