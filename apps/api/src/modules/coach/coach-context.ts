import { Injectable } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { addDays, fromDbDate, todayIn, toDbDate } from '../../common/dates';
import { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { HabitsService } from '../habits/habits.service';

const D = Prisma.Decimal;
export const CONTEXT_DAYS = 7;
const MEALS = ['breakfast', 'lunch', 'dinner', 'snack'] as const;

/**
 * What the coach model may know (ADR-0013). Deliberately excludes energy,
 * weight, BMI, birth date, name and email.
 */
export interface CoachContext {
  days: number;
  daysLogged: number;
  /** Days (of [days]) with at least one entry for each meal. */
  mealsLogged: Record<(typeof MEALS)[number], number>;
  proteinPctOfTarget: number | null;
  proteinIncomplete: boolean;
  fiberPctOfTarget: number | null;
  fiberIncomplete: boolean;
  waterPctOfTarget: number | null;
  habits: { kind: string; doneCount: number; targetDays: number }[];
}

export interface ContextInput {
  dates: string[];
  entries: {
    date: string;
    mealType: string;
    proteinG: Prisma.Decimal | null;
    fiberG: Prisma.Decimal | null;
  }[];
  waterByDate: Map<string, number>;
  targets: { proteinG: number; fiberG: number; waterMl: number } | null;
  habits: { kind: string; active: boolean; doneCount: number; targetDays: number }[];
}

const pct = (value: Prisma.Decimal, target: number) =>
  target > 0 ? value.div(target).mul(100).toDecimalPlaces(0, D.ROUND_HALF_UP).toNumber() : null;

/** Pure: averages over logged days (protein/fiber) or all days (water). */
export function buildCoachContext(input: ContextInput): CoachContext {
  const byDate = new Map(input.dates.map((d) => [d, [] as ContextInput['entries']]));
  for (const e of input.entries) byDate.get(e.date)?.push(e);
  const logged = [...byDate.values()].filter((list) => list.length > 0);

  const mealsLogged = Object.fromEntries(
    MEALS.map((m) => [m, logged.filter((list) => list.some((e) => e.mealType === m)).length]),
  ) as CoachContext['mealsLogged'];

  const avgKnown = (key: 'proteinG' | 'fiberG') => {
    if (logged.length === 0) return { avg: null, incomplete: false };
    let total = new D(0);
    let incomplete = false;
    for (const list of logged) {
      for (const e of list) {
        const v = e[key];
        if (v === null) incomplete = true;
        else total = total.add(v);
      }
    }
    return { avg: total.div(logged.length), incomplete };
  };
  const protein = avgKnown('proteinG');
  const fiber = avgKnown('fiberG');
  const t = input.targets;
  const waterAvg = new D(
    input.dates.reduce((sum, d) => sum + (input.waterByDate.get(d) ?? 0), 0),
  ).div(input.dates.length || 1);

  return {
    days: input.dates.length,
    daysLogged: logged.length,
    mealsLogged,
    proteinPctOfTarget: t && protein.avg ? pct(protein.avg, t.proteinG) : null,
    proteinIncomplete: protein.incomplete,
    fiberPctOfTarget: t && fiber.avg ? pct(fiber.avg, t.fiberG) : null,
    fiberIncomplete: fiber.incomplete,
    waterPctOfTarget: t ? pct(waterAvg, t.waterMl) : null,
    habits: input.habits
      .filter((h) => h.active)
      .map(({ kind, doneCount, targetDays }) => ({ kind, doneCount, targetDays })),
  };
}

@Injectable()
export class CoachContextLoader {
  constructor(
    private readonly prisma: PrismaService,
    private readonly dates: DateGuard,
    private readonly habits: HabitsService,
  ) {}

  async load(userId: string): Promise<CoachContext> {
    const to = todayIn(await this.dates.timezoneOf(userId));
    const from = addDays(to, -(CONTEXT_DAYS - 1));
    const range = { gte: toDbDate(from), lte: toDbDate(to) };
    const [entries, water, targets, week] = await Promise.all([
      this.prisma.diaryEntry.findMany({
        where: { userId, date: range },
        select: { date: true, mealType: true, proteinG: true, fiberG: true },
      }),
      this.prisma.hydrationEntry.groupBy({
        by: ['date'],
        where: { userId, date: range },
        _sum: { amountMl: true },
      }),
      this.prisma.targets.findUnique({ where: { userId } }),
      this.habits.week(userId, from),
    ]);
    return buildCoachContext({
      dates: Array.from({ length: CONTEXT_DAYS }, (_, i) => addDays(from, i)),
      entries: entries.map((e) => ({ ...e, date: fromDbDate(e.date) })),
      waterByDate: new Map(water.map((w) => [fromDbDate(w.date), w._sum.amountMl ?? 0])),
      targets: targets
        ? { proteinG: targets.proteinG, fiberG: targets.fiberG, waterMl: targets.waterMl }
        : null,
      habits: week.habits,
    });
  }
}
