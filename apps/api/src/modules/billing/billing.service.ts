import { Inject, Injectable } from '@nestjs/common';
import { z } from 'zod';
import { AppError } from '../../common/app-error';
import { ENV, type Env } from '../../config/env';
import { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import {
  applyEvent,
  type BillingConfig,
  candidateUserIds,
  concernsEntitlement,
  type EventOutcome,
  isActive,
  preCheck,
  type RevenueCatEvent,
  type SubscriptionState,
  transferIds,
} from './revenuecat';

export const subscriptionSchema = z.object({
  plan: z.enum(['free', 'premium']),
  premium: z
    .object({
      active: z.boolean(),
      expiresAt: z.string().nullable(),
      willRenew: z.boolean(),
      billingIssue: z.boolean(),
      store: z.string().nullable(),
      productId: z.string().nullable(),
    })
    .nullable(),
  limits: z.object({ aiDaily: z.number().int(), coachDaily: z.number().int() }),
  /** False until the RevenueCat webhook is configured on the server. */
  purchasesEnabled: z.boolean(),
  environment: z.enum(['sandbox', 'production']),
});
export type SubscriptionDto = z.infer<typeof subscriptionSchema>;

export interface PlanLimits {
  premium: boolean;
  aiDaily: number;
  coachDaily: number;
}

@Injectable()
export class BillingService {
  private readonly cfg: BillingConfig;

  constructor(
    @Inject(ENV) private readonly env: Env,
    private readonly prisma: PrismaService,
  ) {
    this.cfg = {
      entitlementId: env.REVENUECAT_ENTITLEMENT_ID,
      environment: env.BILLING_ENVIRONMENT,
    };
  }

  async limitsFor(userId: string, now = new Date()): Promise<PlanLimits> {
    const sub = await this.prisma.subscription.findUnique({ where: { userId } });
    const premium = isActive(sub, now);
    return {
      premium,
      aiDaily: premium
        ? this.env.AI_DAILY_LIMIT_PER_USER_PREMIUM
        : this.env.AI_DAILY_LIMIT_PER_USER,
      coachDaily: premium
        ? this.env.COACH_DAILY_LIMIT_PER_USER_PREMIUM
        : this.env.COACH_DAILY_LIMIT_PER_USER,
    };
  }

  async subscription(userId: string, now = new Date()): Promise<SubscriptionDto> {
    const sub = await this.prisma.subscription.findUnique({ where: { userId } });
    const limits = await this.limitsFor(userId, now);
    return {
      plan: limits.premium ? 'premium' : 'free',
      premium: sub
        ? {
            active: limits.premium,
            expiresAt: sub.expiresAt?.toISOString() ?? null,
            willRenew: sub.willRenew,
            billingIssue: sub.billingIssue,
            store: sub.store,
            productId: sub.productId,
          }
        : null,
      limits: { aiDaily: limits.aiDaily, coachDaily: limits.coachDaily },
      purchasesEnabled: !!this.env.REVENUECAT_WEBHOOK_AUTH,
      environment: this.cfg.environment,
    };
  }

  /**
   * Processes one webhook event exactly once (by event id). Always resolves for a
   * well-formed event so RevenueCat stops retrying; the outcome is recorded.
   */
  async handleEvent(event: RevenueCatEvent): Promise<{ outcome: EventOutcome | 'duplicate' }> {
    try {
      return await this.prisma.$transaction(async (tx) => {
        const eventAt = new Date(event.event_timestamp_ms);
        const record = (outcome: string, userId: string | null) =>
          tx.billingEvent.create({
            data: {
              id: event.id,
              type: event.type,
              environment: event.environment,
              userId,
              outcome,
              eventAt,
            },
          });

        const early = preCheck(event, this.cfg);
        if (early) {
          await record(early, null);
          return { outcome: early };
        }
        if (event.type === 'TRANSFER') return { outcome: await this.transfer(tx, event, record) };
        if (!concernsEntitlement(event, this.cfg)) {
          await record('ignored_entitlement', null);
          return { outcome: 'ignored_entitlement' as const };
        }

        const candidates = candidateUserIds(event);
        const user = candidates.length
          ? await tx.user.findFirst({ where: { id: { in: candidates } }, select: { id: true } })
          : null;
        if (!user) {
          // Unknown or deleted account: acknowledged, nothing to update.
          await record('unknown_user', null);
          return { outcome: 'unknown_user' as const };
        }
        await tx.$queryRaw`SELECT 1 AS ok FROM (SELECT pg_advisory_xact_lock(hashtext(${`${user.id}:billing`}))) AS l`;
        const current = await tx.subscription.findUnique({ where: { userId: user.id } });
        const { outcome, next } = applyEvent(current, event);
        if (outcome === 'applied' && next) await this.save(tx, user.id, next);
        await record(outcome, user.id);
        return { outcome };
      });
    } catch (e) {
      // Retried delivery of an event already processed.
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        return { outcome: 'duplicate' };
      }
      throw e;
    }
  }

  /**
   * TRANSFER moves purchases between app user ids: access is revoked from the
   * previous owners. The new owner gets access with the next event that carries
   * an expiration (renewal), or a restore once server-side sync exists (ADR-0015).
   */
  private async transfer(
    tx: Prisma.TransactionClient,
    event: RevenueCatEvent,
    record: (outcome: string, userId: string | null) => Promise<unknown>,
  ): Promise<EventOutcome> {
    const eventAt = new Date(event.event_timestamp_ms);
    const from = transferIds(event.transferred_from);
    const to = transferIds(event.transferred_to);
    for (const userId of from) {
      await tx.$queryRaw`SELECT 1 AS ok FROM (SELECT pg_advisory_xact_lock(hashtext(${`${userId}:billing`}))) AS l`;
    }
    const revoked = await tx.subscription.updateMany({
      where: { userId: { in: from }, lastEventAt: { lte: eventAt } },
      // Revocation is immediate: never later than processing time.
      data: {
        expiresAt: new Date(Math.min(eventAt.getTime(), Date.now())),
        willRenew: false,
        lastEventAt: eventAt,
      },
    });
    const recipient = to.length
      ? await tx.user.findFirst({ where: { id: { in: to } }, select: { id: true } })
      : null;
    const outcome: EventOutcome = revoked.count > 0 ? 'applied' : 'recorded';
    await record(outcome, recipient?.id ?? null);
    return outcome;
  }

  private save(tx: Prisma.TransactionClient, userId: string, s: SubscriptionState) {
    const data = {
      entitlement: this.cfg.entitlementId,
      environment: this.cfg.environment,
      productId: s.productId,
      store: s.store,
      periodType: s.periodType,
      expiresAt: s.expiresAt,
      willRenew: s.willRenew,
      billingIssue: s.billingIssue,
      lastEventAt: s.lastEventAt,
    };
    return tx.subscription.upsert({ where: { userId }, update: data, create: { userId, ...data } });
  }

  assertWebhookEnabled(): string {
    const auth = this.env.REVENUECAT_WEBHOOK_AUTH;
    if (!auth)
      throw new AppError(503, 'BILLING_NOT_CONFIGURED', 'Billing webhook is not configured');
    return auth;
  }
}
