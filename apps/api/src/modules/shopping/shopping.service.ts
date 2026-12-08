import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { Prisma, type ShoppingItem } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { foodName } from '../foods/food.mapper';
import {
  MAX_SHOPPING_ITEMS,
  type FromRecipesInput,
  type ShoppingItemDto,
  type ShoppingItemInput,
} from './shopping.schemas';

const D = Prisma.Decimal;

/**
 * Grams to buy per food for the chosen recipes: each ingredient scaled by
 * servings wanted / servings the recipe makes, summed per food (decimal).
 */
export function aggregateIngredients(
  recipes: { servings: number; ingredients: { foodId: string; grams: Prisma.Decimal }[] }[],
  wanted: number[],
): Map<string, Prisma.Decimal> {
  const totals = new Map<string, Prisma.Decimal>();
  recipes.forEach((recipe, i) => {
    const factor = new D(wanted[i] ?? 0).div(recipe.servings);
    for (const ing of recipe.ingredients) {
      const prev = totals.get(ing.foodId) ?? new D(0);
      totals.set(ing.foodId, prev.add(ing.grams.mul(factor)));
    }
  });
  for (const [k, v] of totals) totals.set(k, v.toDecimalPlaces(2, D.ROUND_HALF_UP));
  return totals;
}

@Injectable()
export class ShoppingService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string): Promise<ShoppingItemDto[]> {
    const items = await this.prisma.shoppingItem.findMany({
      where: { userId },
      orderBy: [{ checked: 'asc' }, { createdAt: 'asc' }, { id: 'asc' }],
    });
    return items.map(toDto);
  }

  /** Create-or-replace. An id owned by someone else is reported as not found. */
  async upsert(userId: string, id: string, input: ShoppingItemInput): Promise<ShoppingItemDto> {
    if (input.foodId) await this.assertFoodVisible(userId, input.foodId);
    const data = {
      label: input.label,
      foodId: input.foodId,
      grams: input.grams === null ? null : new D(input.grams).toDecimalPlaces(2, D.ROUND_HALF_UP),
      checked: input.checked,
    };
    const existing = await this.prisma.shoppingItem.findUnique({ where: { id } });
    if (existing && existing.userId !== userId) {
      throw AppError.notFound('ITEM_NOT_FOUND', 'Shopping item not found');
    }
    if (existing) {
      return toDto(await this.prisma.shoppingItem.update({ where: { id }, data }));
    }
    await this.assertCapacity(userId, 1);
    try {
      return toDto(await this.prisma.shoppingItem.create({ data: { id, userId, ...data } }));
    } catch (e) {
      // Concurrent replay of the same create: apply as an update.
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        return this.upsert(userId, id, input);
      }
      throw e;
    }
  }

  /** Idempotent: deleting a missing (or foreign) id is a no-op. */
  async remove(userId: string, id: string): Promise<void> {
    await this.prisma.shoppingItem.deleteMany({ where: { id, userId } });
  }

  /**
   * Adds the ingredients of the chosen recipes, merging grams into pending
   * (unchecked) items of the same food. Applied once per requestId.
   */
  async addFromRecipes(
    userId: string,
    input: FromRecipesInput,
    locale: string,
  ): Promise<ShoppingItemDto[]> {
    const ids = [...new Set(input.recipes.map((r) => r.recipeId))];
    const recipes = await this.prisma.recipe.findMany({
      where: { id: { in: ids }, ownerId: userId },
      include: { ingredients: { include: { food: true }, orderBy: { sortOrder: 'asc' } } },
    });
    const byId = new Map(recipes.map((r) => [r.id, r]));
    const missing = input.recipes.flatMap((r, i) =>
      byId.has(r.recipeId) ? [] : [{ field: `recipes.${i}.recipeId`, message: 'Recipe not found' }],
    );
    if (missing.length > 0) {
      throw new AppError(404, 'RECIPE_NOT_FOUND', 'Recipe not found', missing);
    }
    const chosen = input.recipes.map((r) => byId.get(r.recipeId)!);
    const totals = aggregateIngredients(
      chosen,
      input.recipes.map((r) => r.servings),
    );
    const foods = new Map(chosen.flatMap((r) => r.ingredients.map((i) => [i.foodId, i.food])));
    const labels = new Map([...foods].map(([id, f]) => [id, foodName(f, locale)]));
    await this.mergeTotals(userId, input.requestId, totals, labels);
    return this.list(userId);
  }

  /**
   * Adds grams per food to the list, merging into pending (unchecked) items of
   * the same food; creates the rest labelled from [labels]. Applied once per
   * [requestId] (a replay is a no-op). Shared by recipes and the meal plan.
   */
  async mergeTotals(
    userId: string,
    requestId: string,
    totals: Map<string, Prisma.Decimal>,
    labels: Map<string, string>,
  ): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      try {
        await tx.shoppingRequest.create({ data: { userId, requestId } });
      } catch (e) {
        if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') return;
        throw e;
      }
      const pending = await tx.shoppingItem.findMany({
        where: { userId, checked: false, foodId: { in: [...totals.keys()] } },
        orderBy: { createdAt: 'asc' },
      });
      const pendingByFood = new Map<string, ShoppingItem>();
      for (const p of pending)
        if (p.foodId && !pendingByFood.has(p.foodId)) pendingByFood.set(p.foodId, p);

      const toCreate: Prisma.ShoppingItemCreateManyInput[] = [];
      for (const [foodId, grams] of totals) {
        const existing = pendingByFood.get(foodId);
        if (existing) {
          await tx.shoppingItem.update({
            where: { id: existing.id },
            // Unknown amount stays unknown (a manual item without grams).
            data: existing.grams === null ? {} : { grams: existing.grams.add(grams) },
          });
        } else {
          toCreate.push({
            id: crypto.randomUUID(),
            userId,
            foodId,
            label: labels.get(foodId) ?? '?',
            grams,
          });
        }
      }
      const count = await tx.shoppingItem.count({ where: { userId } });
      if (count + toCreate.length > MAX_SHOPPING_ITEMS) {
        throw new AppError(422, 'LIST_FULL', `The list is limited to ${MAX_SHOPPING_ITEMS} items`);
      }
      // createMany shares one timestamp; stagger by 1 ms to keep the given order.
      const base = Date.now();
      await tx.shoppingItem.createMany({
        data: toCreate.map((row, i) => ({ ...row, createdAt: new Date(base + i) })),
      });
    });
  }

  private async assertFoodVisible(userId: string, foodId: string): Promise<void> {
    const food = await this.prisma.food.findFirst({
      where: { id: foodId, OR: [{ ownerId: null }, { ownerId: userId }] },
      select: { id: true },
    });
    if (!food) {
      throw new AppError(422, 'FOOD_NOT_FOUND', 'Food not found', [
        { field: 'foodId', message: 'Food not found' },
      ]);
    }
  }

  private async assertCapacity(userId: string, adding: number): Promise<void> {
    const count = await this.prisma.shoppingItem.count({ where: { userId } });
    if (count + adding > MAX_SHOPPING_ITEMS) {
      throw new AppError(422, 'LIST_FULL', `The list is limited to ${MAX_SHOPPING_ITEMS} items`);
    }
  }
}

function toDto(i: ShoppingItem): ShoppingItemDto {
  return {
    id: i.id,
    label: i.label,
    foodId: i.foodId,
    grams: i.grams?.toNumber() ?? null,
    checked: i.checked,
    createdAt: i.createdAt.toISOString(),
    updatedAt: i.updatedAt.toISOString(),
  };
}
