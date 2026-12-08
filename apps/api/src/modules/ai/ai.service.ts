import { Inject, Injectable, Logger } from '@nestjs/common';
import { ENV, type Env } from '../../config/env';
import { AppError } from '../../common/app-error';
import { PrismaService } from '../../prisma/prisma.service';
import { BillingService } from '../billing/billing.service';
import { FoodsService } from '../foods/foods.service';
import { modelOutputSchema, type MealAnalysis, type ModelOutput } from './ai.schemas';
import { findPromptsDir, loadPrompt } from './prompt-loader';
import {
  AI_PROVIDER,
  AiProviderError,
  type AiInput,
  type AiProvider,
} from './providers/ai-provider';

export const PROMPT_ID = 'meal-analysis.v1';
const KNOWN_WARNINGS = new Set(['NO_FOOD_DETECTED', 'POSSIBLE_HIDDEN_FAT', 'LOW_IMAGE_QUALITY']);

/** Detects image type from magic bytes; the client-declared content type is not trusted. */
export function sniffImage(bytes: Buffer): 'image/jpeg' | 'image/png' | 'image/webp' | null {
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff)
    return 'image/jpeg';
  if (
    bytes.length >= 8 &&
    bytes.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))
  ) {
    return 'image/png';
  }
  if (
    bytes.length >= 12 &&
    bytes.toString('ascii', 0, 4) === 'RIFF' &&
    bytes.toString('ascii', 8, 12) === 'WEBP'
  ) {
    return 'image/webp';
  }
  return null;
}

/** Normalizes validated model output: ordered ranges, trimmed labels, known warnings only. */
export function sanitizeOutput(out: ModelOutput): ModelOutput {
  const seen = new Set<string>();
  const items = out.items
    .map((i) => {
      const [min, suggested, max] = [
        i.portionGrams.min,
        i.portionGrams.suggested,
        i.portionGrams.max,
      ]
        .map((n) => Math.round(n))
        .sort((a, b) => a - b) as [number, number, number];
      return {
        ...i,
        label: i.label.replace(/\s+/g, ' ').trim(),
        portionGrams: { min, suggested, max },
      };
    })
    .filter((i) => {
      const key = i.label.toLowerCase();
      if (!i.label || seen.has(key)) return false;
      seen.add(key);
      return true;
    });
  return { items, warnings: [...new Set(out.warnings.filter((w) => KNOWN_WARNINGS.has(w)))] };
}

@Injectable()
export class AiService {
  private readonly logger = new Logger('AI');
  private readonly systemPrompt: string;

  constructor(
    @Inject(AI_PROVIDER) private readonly provider: AiProvider,
    @Inject(ENV) private readonly env: Env,
    private readonly prisma: PrismaService,
    private readonly foods: FoodsService,
    private readonly billing: BillingService,
  ) {
    this.systemPrompt = loadPrompt(PROMPT_ID, findPromptsDir(__dirname, env.AI_PROMPTS_DIR));
  }

  async analyze(userId: string, input: AiInput, locale: string): Promise<MealAnalysis> {
    // Reserve quota BEFORE calling the (paid) provider so concurrent requests cannot bypass it.
    const analysisId = await this.reserveQuota(userId, input.kind);
    const started = Date.now();
    let model = 'unknown';
    let tokens: { inputTokens: number | null; outputTokens: number | null } = {
      inputTokens: null,
      outputTokens: null,
    };
    const finish = (outcome: string, candidateCount: number) =>
      this.prisma.aiAnalysis.update({
        where: { id: analysisId },
        data: { model, ...tokens, candidateCount, latencyMs: Date.now() - started, outcome },
      });

    let output: ModelOutput;
    try {
      const raw = await this.provider.analyze(input, locale, this.systemPrompt);
      model = raw.model;
      tokens = { inputTokens: raw.inputTokens, outputTokens: raw.outputTokens };
      const parsed = modelOutputSchema.safeParse(raw.json);
      if (!parsed.success) {
        throw new AiProviderError('parse', 'Model output failed schema validation');
      }
      output = sanitizeOutput(parsed.data);
    } catch (e) {
      const reason = e instanceof AiProviderError ? e.reason : 'http';
      await finish(`error_${reason}`, 0);
      // Metrics only: no image, prompt, user text or model output in logs.
      this.logger.warn(`analysis failed provider=${this.provider.name} reason=${reason}`);
      if (reason === 'timeout') {
        throw new AppError(
          504,
          'AI_TIMEOUT',
          'The analysis took too long. Try again or log manually.',
        );
      }
      if (reason === 'refused') {
        throw new AppError(422, 'AI_REFUSED', 'This content could not be analyzed.');
      }
      throw new AppError(
        502,
        'AI_UNAVAILABLE',
        'The analysis is unavailable. Log the meal manually.',
      );
    }

    try {
      const candidates = await Promise.all(
        output.items.map(async (item) => ({
          label: item.label,
          preparation: item.preparation,
          confidence: item.confidence,
          portionGrams: item.portionGrams,
          matches: (
            await this.foods.search(userId, { q: item.label.slice(0, 80), limit: 3 }, locale)
          ).items,
        })),
      );
      await finish('ok', candidates.length);
      return {
        analysisId,
        provider: this.provider.name,
        isSimulated: this.provider.isSimulated,
        candidates,
        warnings: output.warnings,
      };
    } catch (e) {
      await finish('error_matching', 0);
      throw e;
    }
  }

  /**
   * Atomically checks the rolling 24 h limit and inserts a `pending` row, serialized per
   * user with a transaction-scoped advisory lock.
   */
  private async reserveQuota(userId: string, inputKind: string): Promise<string> {
    const { aiDaily } = await this.billing.limitsFor(userId);
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 AS ok FROM (SELECT pg_advisory_xact_lock(hashtext(${userId}))) AS l`;
      const since = new Date(Date.now() - 24 * 3600 * 1000);
      // The coach has its own quota (ADR-0013).
      const used = await tx.aiAnalysis.count({
        where: { userId, createdAt: { gte: since }, inputKind: { not: 'coach' } },
      });
      if (used >= aiDaily) {
        throw new AppError(
          429,
          'AI_DAILY_LIMIT',
          'Daily analysis limit reached. You can still log manually.',
        );
      }
      const row = await tx.aiAnalysis.create({
        data: {
          userId,
          provider: this.provider.name,
          model: 'pending',
          inputKind,
          isSimulated: this.provider.isSimulated,
          candidateCount: 0,
          latencyMs: 0,
          outcome: 'pending',
        },
        select: { id: true },
      });
      return row.id;
    });
  }
}
