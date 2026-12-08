import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { DateGuard } from '../../common/date-guard';
import { fromDbDate, toDbDate } from '../../common/dates';
import {
  Prisma,
  type DiaryEntry,
  type Food,
  type FoodPortion,
} from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { foodName, toPortion, toSource } from '../foods/food.mapper';
import { FoodsService } from '../foods/foods.service';
import { toTargetsDto } from '../me/me.service';
import {
  pickNutrients,
  resolveGrams,
  scalePer100g,
  sumNutrients,
  toApiNutrients,
  type NutrientValues,
} from '../nutrition/nutrients';
import {
  MEAL_TYPES,
  type CreateEntryInput,
  type DaySummary,
  type DiaryEntryDto,
  type UpdateEntryInput,
} from './diary.schemas';

const D = Prisma.Decimal;
type EntryWithRefs = DiaryEntry & { food: Food; portion: FoodPortion | null };

@Injectable()
export class DiaryService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly foods: FoodsService,
    private readonly dates: DateGuard,
  ) {}

  /** Returns [entry, created]. Idempotent by (userId, clientId). */
  async create(
    userId: string,
    input: CreateEntryInput,
    locale: string,
  ): Promise<[DiaryEntryDto, boolean]> {
    const existing = await this.prisma.diaryEntry.findUnique({
      where: { userId_clientId: { userId, clientId: input.clientId } },
      include: { food: true, portion: true },
    });
    if (existing) return [this.toDto(existing, locale), false];

    await this.dates.assertLoggable(userId, input.date);
    const food = await this.foods.getVisible(userId, input.foodId);
    const computed = this.compute(food, input);
    try {
      const entry = await this.prisma.diaryEntry.create({
        data: {
          userId,
          clientId: input.clientId,
          date: toDbDate(input.date),
          mealType: input.mealType,
          origin: input.origin,
          foodId: food.id,
          ...computed,
        },
        include: { food: true, portion: true },
      });
      return [this.toDto(entry, locale), true];
    } catch (e) {
      // Concurrent retry with the same clientId: return the winner.
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        const winner = await this.prisma.diaryEntry.findUniqueOrThrow({
          where: { userId_clientId: { userId, clientId: input.clientId } },
          include: { food: true, portion: true },
        });
        return [this.toDto(winner, locale), false];
      }
      throw e;
    }
  }

  async update(
    userId: string,
    id: string,
    input: UpdateEntryInput,
    locale: string,
  ): Promise<DiaryEntryDto> {
    const entry = await this.prisma.diaryEntry.findFirst({ where: { id, userId } });
    if (!entry) throw AppError.notFound('ENTRY_NOT_FOUND', 'Diary entry not found');
    const amountChanged = input.grams !== undefined || input.portionId !== undefined;
    const data: Prisma.DiaryEntryUncheckedUpdateInput = {};
    if (input.mealType) data.mealType = input.mealType;
    if (amountChanged) {
      const food = await this.foods.getVisible(userId, entry.foodId);
      Object.assign(data, this.compute(food, input));
    }
    const updated = await this.prisma.diaryEntry.update({
      where: { id },
      data,
      include: { food: true, portion: true },
    });
    return this.toDto(updated, locale);
  }

  async remove(userId: string, id: string): Promise<void> {
    const { count } = await this.prisma.diaryEntry.deleteMany({ where: { id, userId } });
    if (count === 0) throw AppError.notFound('ENTRY_NOT_FOUND', 'Diary entry not found');
  }

  async day(userId: string, date: string, locale: string): Promise<DaySummary> {
    const dbDate = toDbDate(date);
    const [entries, water, targets] = await Promise.all([
      this.prisma.diaryEntry.findMany({
        where: { userId, date: dbDate },
        include: { food: true, portion: true },
        orderBy: { createdAt: 'asc' },
      }),
      this.prisma.hydrationEntry.findMany({
        where: { userId, date: dbDate },
        orderBy: { createdAt: 'asc' },
      }),
      this.prisma.targets.findUnique({ where: { userId } }),
    ]);

    const all = sumNutrients(entries.map((e) => pickNutrients(e)));
    const meals = MEAL_TYPES.map((mealType) => {
      const mealEntries = entries.filter((e) => e.mealType === mealType);
      return {
        mealType,
        totals: toApiNutrients(sumNutrients(mealEntries.map((e) => pickNutrients(e))).totals),
        entries: mealEntries.map((e) => this.toDto(e, locale)),
      };
    });
    return {
      date,
      targets: targets ? toTargetsDto(targets) : null,
      totals: toApiNutrients(all.totals),
      unknown: all.unknown,
      meals,
      water: {
        totalMl: water.reduce((s, w) => s + w.amountMl, 0),
        targetMl: targets?.waterMl ?? null,
        entries: water.map((w) => ({
          id: w.id,
          clientId: w.clientId,
          date: fromDbDate(w.date),
          amountMl: w.amountMl,
          createdAt: w.createdAt.toISOString(),
        })),
      },
    };
  }

  private compute(
    food: Food & { portions: FoodPortion[] },
    input: { grams?: number; portionId?: string; quantity?: number },
  ): {
    grams: Prisma.Decimal;
    portionId: string | null;
    quantity: Prisma.Decimal | null;
  } & NutrientValues {
    let portion: FoodPortion | undefined;
    if (input.portionId !== undefined) {
      portion = food.portions.find((p) => p.id === input.portionId);
      if (!portion)
        throw new AppError(422, 'PORTION_MISMATCH', 'Portion does not belong to this food');
    }
    const quantity = input.quantity !== undefined ? new D(input.quantity) : undefined;
    const grams = resolveGrams({
      grams: input.grams !== undefined ? new D(input.grams) : undefined,
      portionGrams: portion?.grams,
      quantity,
    });
    if (grams.gt(5000)) throw new AppError(422, 'AMOUNT_TOO_LARGE', 'Amount exceeds 5 kg');
    return {
      grams,
      portionId: portion?.id ?? null,
      quantity: portion && quantity ? quantity : null,
      ...scalePer100g(pickNutrients(food), grams),
    };
  }

  toDto(e: EntryWithRefs, locale: string): DiaryEntryDto {
    return {
      id: e.id,
      clientId: e.clientId,
      date: fromDbDate(e.date),
      mealType: e.mealType,
      origin: e.origin,
      food: {
        id: e.food.id,
        name: foodName(e.food, locale),
        brand: e.food.brand,
        source: toSource(e.food, locale),
      },
      grams: e.grams.toNumber(),
      portion: e.portion ? toPortion(e.portion, locale) : null,
      quantity: e.quantity?.toNumber() ?? null,
      nutrients: toApiNutrients(pickNutrients(e)),
      createdAt: e.createdAt.toISOString(),
    };
  }
}
