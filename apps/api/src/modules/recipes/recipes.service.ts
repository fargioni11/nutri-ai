import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { Prisma, type Food, type FoodPortion } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { foodName, normalizeSearch, toPortion, toSource } from '../foods/food.mapper';
import { pickNutrients, toApiNutrients, type NutrientValues } from '../nutrition/nutrients';
import { computeRecipe, type RecipeMath } from './recipe-math';
import type { RecipeDetail, RecipeInput, RecipeSummary } from './recipes.schemas';

const D = Prisma.Decimal;

const recipeInclude = {
  food: { include: { portions: true } },
  ingredients: { include: { food: true }, orderBy: { sortOrder: 'asc' } },
} satisfies Prisma.RecipeInclude;

type RecipeWithRefs = Prisma.RecipeGetPayload<{ include: typeof recipeInclude }>;

const portionLabels = (servings: number) => ({
  label: `Porción (1/${servings})`,
  labelEn: `Serving (1/${servings})`,
});

@Injectable()
export class RecipesService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string): Promise<RecipeSummary[]> {
    const recipes = await this.prisma.recipe.findMany({
      where: { ownerId: userId },
      include: { food: { include: { portions: true } }, _count: { select: { ingredients: true } } },
      orderBy: { updatedAt: 'desc' },
    });
    return recipes.map((r) => {
      const portion = defaultPortion(r.food.portions);
      const perPortion =
        r.food.energyKcal === null || !portion
          ? null
          : r.food.energyKcal.mul(portion.grams).div(100).toDecimalPlaces(0).toNumber();
      return {
        id: r.id,
        foodId: r.foodId,
        name: r.name,
        servings: r.servings,
        portionGrams: portion?.grams.toNumber() ?? 0,
        energyKcalPerPortion: perPortion,
        ingredientCount: r._count.ingredients,
        updatedAt: r.updatedAt.toISOString(),
      };
    });
  }

  async detail(userId: string, id: string, locale: string): Promise<RecipeDetail> {
    return this.toDetail(await this.getOwned(userId, id), locale);
  }

  async create(userId: string, input: RecipeInput, locale: string): Promise<RecipeDetail> {
    const ingredients = await this.loadIngredients(userId, input);
    const math = this.compute(input, ingredients);
    const id = await this.prisma.$transaction(async (tx) => {
      const food = await tx.food.create({
        data: {
          ...this.foodData(input, math),
          sourceCode: 'RECIPE',
          state: 'prepared',
          ownerId: userId,
          portions: {
            create: [
              { ...portionLabels(input.servings), grams: math.portionGrams, isDefault: true },
            ],
          },
        },
      });
      const recipe = await tx.recipe.create({
        data: {
          ownerId: userId,
          foodId: food.id,
          name: input.name,
          servings: input.servings,
          cookedWeightG: input.cookedWeightG,
          ingredients: { create: this.ingredientRows(input) },
        },
      });
      return recipe.id;
    });
    return this.detail(userId, id, locale);
  }

  /** Full replace. Past diary entries keep their snapshot (ADR-0008). */
  async update(
    userId: string,
    id: string,
    input: RecipeInput,
    locale: string,
  ): Promise<RecipeDetail> {
    const existing = await this.getOwned(userId, id);
    const ingredients = await this.loadIngredients(userId, input);
    const math = this.compute(input, ingredients);
    const portion = defaultPortion(existing.food.portions);
    await this.prisma.$transaction(async (tx) => {
      await tx.food.update({ where: { id: existing.foodId }, data: this.foodData(input, math) });
      if (portion) {
        await tx.foodPortion.update({
          where: { id: portion.id },
          data: { ...portionLabels(input.servings), grams: math.portionGrams },
        });
      } else {
        await tx.foodPortion.create({
          data: {
            foodId: existing.foodId,
            ...portionLabels(input.servings),
            grams: math.portionGrams,
            isDefault: true,
          },
        });
      }
      await tx.recipeIngredient.deleteMany({ where: { recipeId: id } });
      await tx.recipe.update({
        where: { id },
        data: {
          name: input.name,
          servings: input.servings,
          cookedWeightG: input.cookedWeightG,
          ingredients: { create: this.ingredientRows(input) },
        },
      });
    });
    return this.detail(userId, id, locale);
  }

  /** Deletes the recipe and archives its food so diary history still resolves. */
  async remove(userId: string, id: string): Promise<void> {
    const recipe = await this.getOwned(userId, id);
    await this.prisma.$transaction([
      this.prisma.recipe.delete({ where: { id } }),
      this.prisma.food.update({ where: { id: recipe.foodId }, data: { archived: true } }),
    ]);
  }

  private async getOwned(userId: string, id: string): Promise<RecipeWithRefs> {
    const recipe = await this.prisma.recipe.findFirst({
      where: { id, ownerId: userId },
      include: recipeInclude,
    });
    if (!recipe) throw AppError.notFound('RECIPE_NOT_FOUND', 'Recipe not found');
    return recipe;
  }

  /** Ingredient foods must be visible to the user, not archived, and not recipes. */
  private async loadIngredients(userId: string, input: RecipeInput): Promise<Map<string, Food>> {
    const ids = [...new Set(input.ingredients.map((i) => i.foodId))];
    const foods = await this.prisma.food.findMany({
      where: {
        id: { in: ids },
        archived: false,
        OR: [{ ownerId: null }, { ownerId: userId }],
      },
    });
    const byId = new Map(foods.map((f) => [f.id, f]));
    const missing = input.ingredients.flatMap((ing, i) =>
      byId.has(ing.foodId) ? [] : [{ field: `ingredients.${i}.foodId`, message: 'Food not found' }],
    );
    if (missing.length > 0) {
      throw new AppError(422, 'INGREDIENT_NOT_FOUND', 'Some ingredients were not found', missing);
    }
    const nested = input.ingredients.flatMap((ing, i) =>
      byId.get(ing.foodId)!.sourceCode === 'RECIPE'
        ? [{ field: `ingredients.${i}.foodId`, message: 'Recipes cannot be ingredients' }]
        : [],
    );
    if (nested.length > 0) {
      throw new AppError(422, 'NESTED_RECIPE', 'A recipe cannot contain another recipe', nested);
    }
    return byId;
  }

  private compute(input: RecipeInput, foods: Map<string, Food>): RecipeMath {
    return computeRecipe(
      input.ingredients.map((i) => ({
        grams: new D(i.grams).toDecimalPlaces(2, D.ROUND_HALF_UP),
        per100g: pickNutrients(foods.get(i.foodId)!),
      })),
      input.cookedWeightG === null ? null : new D(input.cookedWeightG),
      input.servings,
    );
  }

  private foodData(input: RecipeInput, math: RecipeMath) {
    return {
      name: input.name,
      searchText: normalizeSearch(input.name),
      ...(math.per100g satisfies NutrientValues),
    };
  }

  private ingredientRows(input: RecipeInput) {
    return input.ingredients.map((i, sortOrder) => ({
      foodId: i.foodId,
      grams: new D(i.grams).toDecimalPlaces(2, D.ROUND_HALF_UP),
      sortOrder,
    }));
  }

  private toDetail(recipe: RecipeWithRefs, locale: string): RecipeDetail {
    // Recomputed from current ingredient data; identical to the stored food
    // unless a catalog ingredient changed since the last save.
    const math = computeRecipe(
      recipe.ingredients.map((i) => ({ grams: i.grams, per100g: pickNutrients(i.food) })),
      recipe.cookedWeightG,
      recipe.servings,
    );
    const portion = defaultPortion(recipe.food.portions);
    return {
      id: recipe.id,
      foodId: recipe.foodId,
      name: recipe.name,
      servings: recipe.servings,
      cookedWeightG: recipe.cookedWeightG?.toNumber() ?? null,
      rawWeightG: math.rawWeightG.toNumber(),
      finalWeightG: math.finalWeightG.toNumber(),
      portion: portion
        ? toPortion(portion, locale)
        : { id: recipe.foodId, label: '', grams: math.portionGrams.toNumber() },
      ingredients: recipe.ingredients.map((i, idx) => ({
        id: i.id,
        food: {
          id: i.food.id,
          name: foodName(i.food, locale),
          brand: i.food.brand,
          source: toSource(i.food, locale),
        },
        grams: i.grams.toNumber(),
        nutrients: toApiNutrients(math.contributions[idx] ?? pickNutrients({})),
      })),
      totals: toApiNutrients(math.totals),
      unknown: math.unknown,
      nutrientsPer100g: toApiNutrients(math.per100g),
      nutrientsPerPortion: toApiNutrients(math.perPortion),
      createdAt: recipe.createdAt.toISOString(),
      updatedAt: recipe.updatedAt.toISOString(),
    };
  }
}

function defaultPortion(portions: FoodPortion[]): FoodPortion | undefined {
  return portions.find((p) => p.isDefault) ?? portions[0];
}
