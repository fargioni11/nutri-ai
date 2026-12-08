import { Inject, Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { ENV, type Env } from '../../config/env';
import type { CoachMemory } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { BillingService } from '../billing/billing.service';
import { findPromptsDir, loadPrompt } from '../ai/prompt-loader';
import { AI_PROVIDER, AiProviderError, type AiProvider } from '../ai/providers/ai-provider';
import { CoachContextLoader } from './coach-context';
import { buildCoachUserContent, COACH_PROMPT_ID } from './coach-prompt';
import {
  classifyInput,
  isSafeOutput,
  referral,
  safeFallback,
  type SafetyCategory,
} from './coach-safety';
import {
  coachModelOutputSchema,
  MEMORY_CONSENT_VERSION,
  MEMORY_MAX_ITEMS,
  type CoachMessageInput,
  type CoachReply,
  type CoachSettingsDto,
  type MemoryItemDto,
} from './coach.schemas';

const COACH_KIND = 'coach';

/** Turns validated model output into what may be shown (ADR-0013, layer 4). */
export function filterModelOutput(
  raw: unknown,
  locale: string,
  memoryEnabled: boolean,
): {
  kind: 'coach' | 'safety';
  category: SafetyCategory | null;
  reply: string;
  suggestions: string[];
  memoryProposal: string | null;
  outcome: string;
} {
  const parsed = coachModelOutputSchema.safeParse(raw);
  if (!parsed.success) throw new AiProviderError('parse', 'Coach output failed validation');
  const out = parsed.data;
  if (out.safetyFlag !== 'none') {
    const category = out.safetyFlag;
    return {
      kind: 'safety',
      category,
      reply: referral(category, locale),
      suggestions: [],
      memoryProposal: null,
      outcome: 'model_flag',
    };
  }
  if (!isSafeOutput(out.reply)) {
    return {
      kind: 'coach',
      category: null,
      reply: safeFallback(locale),
      suggestions: [],
      memoryProposal: null,
      outcome: 'blocked_output',
    };
  }
  const proposal = out.memoryProposal;
  return {
    kind: 'coach',
    category: null,
    reply: out.reply,
    suggestions: out.suggestions.filter((s) => isSafeOutput(s) && classifyInput(s) === null),
    memoryProposal:
      memoryEnabled && proposal && isSafeOutput(proposal) && classifyInput(proposal) === null
        ? proposal
        : null,
    outcome: 'ok',
  };
}

@Injectable()
export class CoachService {
  private readonly logger = new Logger('Coach');
  private readonly systemPrompt: string;

  constructor(
    @Inject(AI_PROVIDER) private readonly provider: AiProvider,
    @Inject(ENV) private readonly env: Env,
    private readonly prisma: PrismaService,
    private readonly context: CoachContextLoader,
    private readonly billing: BillingService,
  ) {
    this.systemPrompt = loadPrompt(COACH_PROMPT_ID, findPromptsDir(__dirname, env.AI_PROMPTS_DIR));
  }

  async message(userId: string, input: CoachMessageInput, locale: string): Promise<CoachReply> {
    // Layer 1: risky input never reaches the model and costs nothing. Nothing is
    // stored or logged: even a category could be linked to a person by timestamp.
    const category = classifyInput(input.message);
    if (category) {
      return {
        kind: 'safety',
        category,
        reply: referral(category, locale),
        suggestions: [],
        memoryProposal: null,
        provider: 'rules',
        isSimulated: false,
        remainingToday: null,
      };
    }

    const { id: usageId, remaining } = await this.reserveQuota(userId);
    const started = Date.now();
    const settings = await this.prisma.coachSettings.findUnique({ where: { userId } });
    const memoryEnabled = settings?.memoryEnabled ?? false;
    const [ctx, memory] = await Promise.all([
      this.context.load(userId),
      memoryEnabled
        ? this.prisma.coachMemory.findMany({ where: { userId }, orderBy: { createdAt: 'asc' } })
        : Promise.resolve([] as CoachMemory[]),
    ]);

    let model = 'unknown';
    let tokens = { inputTokens: null as number | null, outputTokens: null as number | null };
    const finish = (outcome: string, count: number) =>
      this.prisma.aiAnalysis.update({
        where: { id: usageId },
        data: { model, ...tokens, candidateCount: count, latencyMs: Date.now() - started, outcome },
      });

    try {
      const raw = await this.provider.coach(
        {
          userContent: buildCoachUserContent({
            context: ctx,
            memory: memory.map((m) => m.text),
            history: input.history,
            message: input.message,
            locale,
          }),
          context: ctx,
          message: input.message,
          locale,
          memoryEnabled,
        },
        this.systemPrompt,
      );
      model = raw.model;
      tokens = { inputTokens: raw.inputTokens, outputTokens: raw.outputTokens };
      const result = filterModelOutput(raw.json, locale, memoryEnabled);
      await finish(result.outcome, result.suggestions.length);
      return {
        kind: result.kind,
        category: result.category,
        reply: result.reply,
        suggestions: result.suggestions,
        memoryProposal: result.memoryProposal,
        provider: this.provider.name,
        isSimulated: this.provider.isSimulated,
        remainingToday: remaining,
      };
    } catch (e) {
      const reason = e instanceof AiProviderError ? e.reason : 'http';
      await finish(`error_${reason}`, 0);
      // Metrics only: no message, context or model output in logs.
      this.logger.warn(`coach failed provider=${this.provider.name} reason=${reason}`);
      if (reason === 'timeout') {
        throw new AppError(504, 'AI_TIMEOUT', 'The coach took too long. Try again.');
      }
      if (reason === 'refused') {
        throw new AppError(422, 'AI_REFUSED', 'The coach could not answer this message.');
      }
      throw new AppError(502, 'AI_UNAVAILABLE', 'The coach is unavailable right now.');
    }
  }

  async settings(userId: string): Promise<CoachSettingsDto> {
    const since = new Date(Date.now() - 24 * 3600 * 1000);
    const [settings, memory, usedToday, limits] = await Promise.all([
      this.prisma.coachSettings.findUnique({ where: { userId } }),
      this.prisma.coachMemory.findMany({ where: { userId }, orderBy: { createdAt: 'asc' } }),
      this.prisma.aiAnalysis.count({
        where: { userId, inputKind: COACH_KIND, createdAt: { gte: since } },
      }),
      this.billing.limitsFor(userId),
    ]);
    return {
      memoryEnabled: settings?.memoryEnabled ?? false,
      consentVersion: settings?.consentVersion ?? null,
      consentedAt: settings?.consentedAt?.toISOString() ?? null,
      memory: memory.map(toMemoryDto),
      memoryMaxItems: MEMORY_MAX_ITEMS,
      dailyLimit: limits.coachDaily,
      usedToday,
      provider: this.provider.name,
      isSimulated: this.provider.isSimulated,
    };
  }

  /** Turning memory on records consent; turning it off deletes every note. */
  async setMemoryEnabled(userId: string, enabled: boolean): Promise<CoachSettingsDto> {
    if (enabled) {
      await this.prisma.coachSettings.upsert({
        where: { userId },
        create: {
          userId,
          memoryEnabled: true,
          consentVersion: MEMORY_CONSENT_VERSION,
          consentedAt: new Date(),
        },
        update: {
          memoryEnabled: true,
          consentVersion: MEMORY_CONSENT_VERSION,
          consentedAt: new Date(),
        },
      });
    } else {
      await this.prisma.$transaction([
        this.prisma.coachMemory.deleteMany({ where: { userId } }),
        this.prisma.coachSettings.upsert({
          where: { userId },
          create: { userId, memoryEnabled: false },
          update: { memoryEnabled: false, consentVersion: null, consentedAt: null },
        }),
      ]);
    }
    return this.settings(userId);
  }

  async addMemory(userId: string, text: string): Promise<MemoryItemDto> {
    const settings = await this.prisma.coachSettings.findUnique({ where: { userId } });
    if (!settings?.memoryEnabled) {
      throw new AppError(409, 'MEMORY_DISABLED', 'Turn on coach memory first');
    }
    // No health data in memory: anything the safety filter flags is refused.
    if (classifyInput(text) !== null || !isSafeOutput(text)) {
      throw new AppError(422, 'MEMORY_SENSITIVE', 'Health details are not stored in coach memory', [
        { field: 'text', message: 'Health details are not stored in coach memory' },
      ]);
    }
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 AS ok FROM (SELECT pg_advisory_xact_lock(hashtext(${`${userId}:coach-memory`}))) AS l`;
      const count = await tx.coachMemory.count({ where: { userId } });
      if (count >= MEMORY_MAX_ITEMS) {
        throw new AppError(
          422,
          'MEMORY_FULL',
          `Coach memory is limited to ${MEMORY_MAX_ITEMS} notes`,
        );
      }
      return toMemoryDto(await tx.coachMemory.create({ data: { userId, text } }));
    });
  }

  /** Idempotent: a missing or foreign id is a no-op. */
  async removeMemory(userId: string, id: string): Promise<void> {
    await this.prisma.coachMemory.deleteMany({ where: { id, userId } });
  }

  async clearMemory(userId: string): Promise<void> {
    await this.prisma.coachMemory.deleteMany({ where: { userId } });
  }

  /** Rolling 24 h coach quota, reserved before the (paid) provider call. */
  private async reserveQuota(userId: string): Promise<{ id: string; remaining: number }> {
    const { coachDaily } = await this.billing.limitsFor(userId);
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 AS ok FROM (SELECT pg_advisory_xact_lock(hashtext(${`${userId}:coach`}))) AS l`;
      const since = new Date(Date.now() - 24 * 3600 * 1000);
      const used = await tx.aiAnalysis.count({
        where: { userId, inputKind: COACH_KIND, createdAt: { gte: since } },
      });
      const limit = coachDaily;
      if (used >= limit) {
        throw new AppError(
          429,
          'COACH_DAILY_LIMIT',
          'Daily coach limit reached. Come back tomorrow.',
        );
      }
      const row = await tx.aiAnalysis.create({
        data: {
          userId,
          provider: this.provider.name,
          model: 'pending',
          inputKind: COACH_KIND,
          isSimulated: this.provider.isSimulated,
          candidateCount: 0,
          latencyMs: 0,
          outcome: 'pending',
        },
        select: { id: true },
      });
      return { id: row.id, remaining: limit - used - 1 };
    });
  }
}

function toMemoryDto(m: CoachMemory): MemoryItemDto {
  return { id: m.id, text: m.text, createdAt: m.createdAt.toISOString() };
}
