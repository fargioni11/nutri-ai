import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { DateGuard } from '../../common/date-guard';
import { addDays, fromDbDate, toDbDate, todayIn } from '../../common/dates';
import { Prisma, type Food, type FoodPortion, type PlanEntry } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { DiaryService } from '../diary/diary.service';
import { MEAL_TYPES } from '../diary/diary.schemas';
import { foodName, toPortion, toSource } from '../foods/food.mapper';
import { toTargetsDto } from '../me/me.service';
import {
  pickNutrients,
  scalePer100g,
  sumNutrients,
  toApiNutrients,
  type NutrientValues,
} from '../nutrition/nutrients';
import type { ShoppingItemDto } from '../shopping/shopping.schemas';
import { ShoppingService } from '../shopping/shopping.service';
import {
  PLAN_FUTURE_DAYS,
  PLAN_MAX_ENTRIES_PER_DAY,
  PLAN_PAST_DAYS,
  type PlanEntryDto,
  type PlanEntryInput,
  type PlanLogResult,
  type PlanRange,
  type PlanShoppingInput,
} from './plan.schemas';

const D = Prisma.Decimal;
type EntryWithRefs = PlanEntry & { food: Food; portion: FoodPortion | null };
const include = { food: true, portion: true } as const;

/** Current grams: the portion's grams today × quantity, else the saved grams. */
export function plannedGrams(e: {
  grams: Prisma.Decimal;
  quantity: Prisma.Decimal | null;
  portion: { grams: Prisma.Decimal } | null;
}): Prisma.Decimal {
  return e.portion && e.quantity
    ? e.portion.grams.mul(e.quantity).toDecimalPlaces(2, D.ROUND_HALF_UP)
    : e.grams;
}

/**
 * Grams per food to buy for planned items: a recipe expands to its
 * ingredients scaled by planned grams / recipe final weight; anything else is
 * bought as planned (decimal, 2 places).
 */
export function shoppingTotals(
  items: { foodId: string; grams: Prisma.Decimal }[],
  recipesByFood: Map<
    string,
    {
      cookedWeightG: Prisma.Decimal | null;
      ingredients: { foodId: string; grams: Prisma.Decimal }[];
    }
  >,
): Map<string, Prisma.Decimal> {
  const totals = new Map<string, Prisma.Decimal>();
  const add = (foodId: string, grams: Prisma.Decimal) =>
    totals.set(foodId, (totals.get(foodId) ?? new D(0)).add(grams));
  for (const item of items) {
    const recipe = recipesByFood.get(item.foodId);
    if (!recipe) {
      add(item.foodId, item.grams);
      continue;
    }
    const finalWeight =
      recipe.cookedWeightG ?? recipe.ingredients.reduce((s, i) => s.add(i.grams), new D(0));
    const factor = item.grams.div(finalWeight);
    for (const ing of recipe.ingredients) add(ing.foodId, ing.grams.mul(factor));
  }
  for (const [k, v] of totals) totals.set(k, v.toDecimalPlaces(2, D.ROUND_HALF_UP));
  return totals;
}

@Injectable()
export class PlanService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly diary: DiaryService,
    private readonly dates: DateGuard,
    private readonly shopping: ShoppingService,
  ) {}

  async range(userId: string, from: string, days: number, locale: string): Promise<PlanRange> {
    const to = addDays(from, days - 1);
    const [entries, targets] = await Promise.all([
      this.prisma.planEntry.findMany({
        where: { userId, date: { gte: toDbDate(from), lte: toDbDate(to) } },
        include,
        orderBy: [{ date: 'asc' }, { createdAt: 'asc' }, { id: 'asc' }],
      }),
      this.prisma.targets.findUnique({ where: { userId } }),
    ]);
    const logged = await this.loggedIds(
      userId,
      entries.map((e) => e.id),
    );
    const dtos = entries.map((e) => this.toDto(e, locale, logged));
    const mealOrder = (m: string) => MEAL_TYPES.indexOf(m as (typeof MEAL_TYPES)[number]);
    return {
      from,
      to,
      targets: targets ? toTargetsDto(targets) : null,
      days: Array.from({ length: days }, (_, i) => {
        const date = addDays(from, i);
        const dayEntries = entries.filter((e) => fromDbDate(e.date) === date);
        const sum = sumNutrients(dayEntries.map((e) => this.nutrients(e)));
        return {
          date,
          totals: toApiNutrients(sum.totals),
          unknown: sum.unknown,
          entries: dtos
            .filter((e) => e.date === date)
            .sort((a, b) => mealOrder(a.mealType) - mealOrder(b.mealType)),
        };
      }),
    };
  }

  /** Create-or-replace by device id. A foreign id is reported as not found. */
  async upsert(
    userId: string,
    id: string,
    input: PlanEntryInput,
    locale: string,
  ): Promise<PlanEntryDto> {
    await this.assertPlannable(userId, input.date);
    const existing = await this.prisma.planEntry.findUnique({ where: { id } });
    if (existing && existing.userId !== userId) {
      throw AppError.notFound('PLAN_ENTRY_NOT_FOUND', 'Plan entry not found');
    }
    const food = await this.prisma.food.findFirst({
      where: { id: input.foodId, OR: [{ ownerId: null }, { ownerId: userId }], archived: false },
      include: { portions: true },
    });
    if (!food) {
      throw new AppError(422, 'FOOD_NOT_FOUND', 'Food not found', [
        { field: 'foodId', message: 'Food not found' },
      ]);
    }
    let portion: FoodPortion | undefined;
    if (input.portionId !== undefined) {
      portion = food.portions.find((p) => p.id === input.portionId);
      if (!portion) {
        throw new AppError(422, 'PORTION_MISMATCH', 'Portion does not belong to this food');
      }
    }
    const grams = portion
      ? portion.grams.mul(input.quantity!).toDecimalPlaces(2, D.ROUND_HALF_UP)
      : new D(input.grams!).toDecimalPlaces(2, D.ROUND_HALF_UP);
    if (grams.gt(5000)) throw new AppError(422, 'AMOUNT_TOO_LARGE', 'Amount exceeds 5 kg');

    const date = toDbDate(input.date);
    const movingDay = !existing || existing.date.getTime() !== date.getTime();
    if (movingDay) {
      const count = await this.prisma.planEntry.count({ where: { userId, date } });
      if (count >= PLAN_MAX_ENTRIES_PER_DAY) {
        throw new AppError(
          422,
          'PLAN_DAY_FULL',
          `At most ${PLAN_MAX_ENTRIES_PER_DAY} items per day`,
        );
      }
    }
    const data = {
      date,
      mealType: input.mealType,
      foodId: food.id,
      portionId: portion?.id ?? null,
      quantity: portion ? new D(input.quantity!) : null,
      grams,
    };
    let saved: EntryWithRefs;
    if (existing) {
      saved = await this.prisma.planEntry.update({ where: { id }, data, include });
    } else {
      try {
        saved = await this.prisma.planEntry.create({ data: { id, userId, ...data }, include });
      } catch (e) {
        // Concurrent replay of the same create: apply as an update.
        if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
          return this.upsert(userId, id, input, locale);
        }
        throw e;
      }
    }
    return this.toDto(saved, locale, await this.loggedIds(userId, [id]));
  }

  /** Idempotent. A diary entry already created from it is kept. */
  async remove(userId: string, id: string): Promise<void> {
    await this.prisma.planEntry.deleteMany({ where: { id, userId } });
  }

  /**
   * Logs the planned item in the diary (origin `plan`). The plan id is the
   * diary clientId, so logging twice returns the same entry.
   */
  async log(userId: string, id: string, locale: string): Promise<[PlanLogResult, boolean]> {
    const entry = await this.prisma.planEntry.findFirst({ where: { id, userId }, include });
    if (!entry) throw AppError.notFound('PLAN_ENTRY_NOT_FOUND', 'Plan entry not found');
    const amount =
      entry.portion && entry.quantity
        ? { portionId: entry.portion.id, quantity: entry.quantity.toNumber() }
        : { grams: entry.grams.toNumber() };
    const [diaryEntry, created] = await this.diary.create(
      userId,
      {
        clientId: entry.id,
        date: fromDbDate(entry.date),
        mealType: entry.mealType,
        foodId: entry.foodId,
        origin: 'plan',
        ...amount,
      },
      locale,
    );
    const dto = this.toDto(entry, locale, new Map([[entry.id, diaryEntry.id]]));
    return [{ entry: dto, diaryEntry }, created];
  }

  /** Adds what the not-yet-logged items of the range need to the shopping list. */
  async toShoppingList(
    userId: string,
    input: PlanShoppingInput,
    locale: string,
  ): Promise<ShoppingItemDto[]> {
    const to = addDays(input.from, input.days - 1);
    const entries = await this.prisma.planEntry.findMany({
      where: { userId, date: { gte: toDbDate(input.from), lte: toDbDate(to) } },
      include,
      orderBy: [{ date: 'asc' }, { createdAt: 'asc' }],
    });
    const logged = await this.loggedIds(
      userId,
      entries.map((e) => e.id),
    );
    const pending = entries.filter((e) => !logged.has(e.id));
    if (pending.length === 0) {
      throw new AppError(422, 'PLAN_EMPTY', 'Nothing planned to buy in this range');
    }
    const recipes = await this.prisma.recipe.findMany({
      where: { ownerId: userId, foodId: { in: [...new Set(pending.map((e) => e.foodId))] } },
      include: { ingredients: { include: { food: true }, orderBy: { sortOrder: 'asc' } } },
    });
    const recipesByFood = new Map(recipes.map((r) => [r.foodId, r]));
    const totals = shoppingTotals(
      pending.map((e) => ({ foodId: e.foodId, grams: plannedGrams(e) })),
      recipesByFood,
    );
    const labels = new Map<string, string>();
    for (const e of pending) labels.set(e.foodId, foodName(e.food, locale));
    for (const r of recipes) {
      for (const i of r.ingredients) labels.set(i.foodId, foodName(i.food, locale));
    }
    await this.shopping.mergeTotals(userId, input.requestId, totals, labels);
    return this.shopping.list(userId);
  }

  private async assertPlannable(userId: string, date: string): Promise<void> {
    const today = todayIn(await this.dates.timezoneOf(userId));
    if (date < addDays(today, -PLAN_PAST_DAYS) || date > addDays(today, PLAN_FUTURE_DAYS)) {
      throw new AppError(
        422,
        'DATE_OUT_OF_RANGE',
        'Plan dates must be within the planning window',
        [
          {
            field: 'date',
            message: `From ${PLAN_PAST_DAYS} days ago to ${PLAN_FUTURE_DAYS} days ahead`,
          },
        ],
      );
    }
  }

  /** planEntryId → diaryEntryId, for items that were logged (clientId = plan id). */
  private async loggedIds(userId: string, ids: string[]): Promise<Map<string, string>> {
    if (ids.length === 0) return new Map();
    const rows = await this.prisma.diaryEntry.findMany({
      where: { userId, clientId: { in: ids } },
      select: { id: true, clientId: true },
    });
    return new Map(rows.map((r) => [r.clientId, r.id]));
  }

  private nutrients(e: EntryWithRefs): NutrientValues {
    return scalePer100g(pickNutrients(e.food), plannedGrams(e));
  }

  private toDto(e: EntryWithRefs, locale: string, logged: Map<string, string>): PlanEntryDto {
    return {
      id: e.id,
      date: fromDbDate(e.date),
      mealType: e.mealType,
      food: {
        id: e.food.id,
        name: foodName(e.food, locale),
        brand: e.food.brand,
        source: toSource(e.food, locale),
      },
      grams: plannedGrams(e).toNumber(),
      portion: e.portion ? toPortion(e.portion, locale) : null,
      quantity: e.portion ? (e.quantity?.toNumber() ?? null) : null,
      nutrients: toApiNutrients(this.nutrients(e)),
      diaryEntryId: logged.get(e.id) ?? null,
    };
  }
}
