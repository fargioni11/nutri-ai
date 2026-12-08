import { Injectable } from '@nestjs/common';
import { z } from 'zod';
import { fromDbDate } from '../../common/dates';
import type { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { toProfileDto, toTargetsDto } from './me.service';

type Decimal = Prisma.Decimal;

/** Bump when the shape changes; documented in docs/API.md (ADR-0014). */
export const EXPORT_FORMAT_VERSION = 1;

const rows = z.array(z.record(z.string(), z.unknown()));
export const dataExportSchema = z.object({
  formatVersion: z.literal(EXPORT_FORMAT_VERSION),
  generatedAt: z.string(),
  account: z.record(z.string(), z.unknown()),
  profile: z.record(z.string(), z.unknown()).nullable(),
  targets: z.record(z.string(), z.unknown()).nullable(),
  diary: rows,
  hydration: rows,
  weights: rows,
  ownFoods: rows,
  recipes: rows,
  shoppingList: rows,
  mealPlan: rows,
  habits: z.object({ settings: rows, checkins: rows }),
  coach: z.object({
    memoryEnabled: z.boolean(),
    consentVersion: z.string().nullable(),
    consentedAt: z.string().nullable(),
    memory: rows,
  }),
  aiUsage: rows,
});
export type DataExport = z.infer<typeof dataExportSchema>;

const num = (d: Decimal | null): number | null => (d === null ? null : d.toNumber());
const iso = (d: Date | null): string | null => (d === null ? null : d.toISOString());

const NUTRIENTS = [
  'energyKcal',
  'proteinG',
  'carbsG',
  'fatG',
  'fiberG',
  'sugarG',
  'saturatedFatG',
  'sodiumMg',
] as const;

/** Nutrient columns as numbers; `null` stays `null` (unknown ≠ zero). */
function nutrients(row: Record<(typeof NUTRIENTS)[number], Decimal | null>) {
  return Object.fromEntries(NUTRIENTS.map((k) => [k, num(row[k])]));
}

/**
 * Everything the app stores about one person, as portable JSON (right of
 * access and portability, ADR-0014). Secrets and internals are excluded:
 * password hash, refresh tokens, search columns. Catalog foods appear only
 * by name/source inside the entries that use them.
 */
@Injectable()
export class DataExportService {
  constructor(private readonly prisma: PrismaService) {}

  async build(userId: string, now = new Date()): Promise<DataExport> {
    const p = this.prisma;
    const foodRef = { select: { id: true, name: true, brand: true, sourceCode: true } } as const;
    const [
      user,
      profile,
      targets,
      diary,
      hydration,
      weights,
      ownFoods,
      recipes,
      shopping,
      plan,
      habitSettings,
      habitCheckins,
      coachSettings,
      coachMemory,
      aiUsage,
    ] = await Promise.all([
      p.user.findUniqueOrThrow({ where: { id: userId } }),
      p.profile.findUnique({ where: { userId } }),
      p.targets.findUnique({ where: { userId } }),
      p.diaryEntry.findMany({
        where: { userId },
        orderBy: [{ date: 'asc' }, { createdAt: 'asc' }],
        include: { food: foodRef, portion: { select: { label: true } } },
      }),
      p.hydrationEntry.findMany({
        where: { userId },
        orderBy: [{ date: 'asc' }, { createdAt: 'asc' }],
      }),
      p.weightEntry.findMany({ where: { userId }, orderBy: { date: 'asc' } }),
      // Recipe-derived foods are exported with their recipe, not as own foods.
      p.food.findMany({
        where: { ownerId: userId, recipe: null },
        orderBy: { createdAt: 'asc' },
        include: { portions: { orderBy: { sortOrder: 'asc' } } },
      }),
      p.recipe.findMany({
        where: { ownerId: userId },
        orderBy: { createdAt: 'asc' },
        include: { ingredients: { orderBy: { sortOrder: 'asc' }, include: { food: foodRef } } },
      }),
      p.shoppingItem.findMany({ where: { userId }, orderBy: { createdAt: 'asc' } }),
      p.planEntry.findMany({
        where: { userId },
        orderBy: [{ date: 'asc' }, { createdAt: 'asc' }],
        include: { food: foodRef, portion: { select: { label: true } } },
      }),
      p.habitSetting.findMany({ where: { userId }, orderBy: { kind: 'asc' } }),
      p.habitCheckin.findMany({ where: { userId }, orderBy: [{ date: 'asc' }, { kind: 'asc' }] }),
      p.coachSettings.findUnique({ where: { userId } }),
      p.coachMemory.findMany({ where: { userId }, orderBy: { createdAt: 'asc' } }),
      p.aiAnalysis.findMany({ where: { userId }, orderBy: { createdAt: 'asc' } }),
    ]);

    return {
      formatVersion: EXPORT_FORMAT_VERSION,
      generatedAt: now.toISOString(),
      account: {
        email: user.email,
        displayName: user.displayName,
        locale: user.locale,
        authProvider: user.authProvider,
        acceptedTermsVersion: user.acceptedTermsVersion,
        adultConfirmedAt: user.adultConfirmedAt.toISOString(),
        createdAt: user.createdAt.toISOString(),
      },
      profile: profile ? toProfileDto(profile) : null,
      targets: targets
        ? { ...toTargetsDto(targets), computedAt: targets.computedAt.toISOString() }
        : null,
      diary: diary.map((e) => ({
        date: fromDbDate(e.date),
        mealType: e.mealType,
        origin: e.origin,
        food: e.food,
        portion: e.portion?.label ?? null,
        quantity: num(e.quantity),
        grams: e.grams.toNumber(),
        ...nutrients(e),
        createdAt: e.createdAt.toISOString(),
        updatedAt: e.updatedAt.toISOString(),
      })),
      hydration: hydration.map((h) => ({
        date: fromDbDate(h.date),
        amountMl: h.amountMl,
        createdAt: h.createdAt.toISOString(),
      })),
      weights: weights.map((w) => ({
        date: fromDbDate(w.date),
        weightKg: w.weightKg.toNumber(),
        source: w.source,
      })),
      ownFoods: ownFoods.map((f) => ({
        id: f.id,
        name: f.name,
        brand: f.brand,
        barcode: f.barcode,
        archived: f.archived,
        per100g: nutrients(f),
        portions: f.portions.map((x) => ({ label: x.label, grams: x.grams.toNumber() })),
        createdAt: f.createdAt.toISOString(),
      })),
      recipes: recipes.map((r) => ({
        name: r.name,
        servings: r.servings,
        cookedWeightG: num(r.cookedWeightG),
        ingredients: r.ingredients.map((i) => ({ food: i.food, grams: i.grams.toNumber() })),
        createdAt: r.createdAt.toISOString(),
        updatedAt: r.updatedAt.toISOString(),
      })),
      shoppingList: shopping.map((s) => ({
        label: s.label,
        grams: num(s.grams),
        checked: s.checked,
        createdAt: s.createdAt.toISOString(),
      })),
      mealPlan: plan.map((e) => ({
        date: fromDbDate(e.date),
        mealType: e.mealType,
        food: e.food,
        portion: e.portion?.label ?? null,
        quantity: num(e.quantity),
        grams: e.grams.toNumber(),
      })),
      habits: {
        settings: habitSettings.map((h) => ({
          kind: h.kind,
          active: h.active,
          targetDays: h.targetDays,
        })),
        checkins: habitCheckins.map((c) => ({ kind: c.kind, date: fromDbDate(c.date) })),
      },
      coach: {
        memoryEnabled: coachSettings?.memoryEnabled ?? false,
        consentVersion: coachSettings?.consentVersion ?? null,
        consentedAt: iso(coachSettings?.consentedAt ?? null),
        memory: coachMemory.map((m) => ({ text: m.text, createdAt: m.createdAt.toISOString() })),
      },
      // Only metadata exists: inputs and outputs were never stored (ADR-0006/0013).
      aiUsage: aiUsage.map((a) => ({
        kind: a.inputKind,
        provider: a.provider,
        model: a.model,
        isSimulated: a.isSimulated,
        outcome: a.outcome,
        inputTokens: a.inputTokens,
        outputTokens: a.outputTokens,
        createdAt: a.createdAt.toISOString(),
      })),
    };
  }
}
