import { z } from 'zod';
import { foodSourceSchema, nutrientsSchema, portionSchema } from '../foods/foods.schemas';
import { MAX_RECIPE_WEIGHT_G } from './recipe-math';

export const recipeInputSchema = z.object({
  name: z.string().trim().min(2).max(120),
  servings: z.number().int().min(1).max(50),
  /** Weighed cooked total; null ⇒ use the raw ingredients sum. */
  cookedWeightG: z.number().gt(0).max(MAX_RECIPE_WEIGHT_G).nullable().default(null),
  ingredients: z
    .array(z.object({ foodId: z.uuid(), grams: z.number().min(0.01).max(5000) }))
    .min(1)
    .max(50),
});

const unknownCounts = z.object({
  energyKcal: z.number().int(),
  proteinG: z.number().int(),
  carbsG: z.number().int(),
  fatG: z.number().int(),
  fiberG: z.number().int(),
  sugarG: z.number().int(),
  saturatedFatG: z.number().int(),
  sodiumMg: z.number().int(),
});

export const recipeDetailSchema = z.object({
  id: z.uuid(),
  /** Derived food to log with `POST /v1/diary/entries` (`origin: recipe`). */
  foodId: z.uuid(),
  name: z.string(),
  servings: z.number().int(),
  cookedWeightG: z.number().nullable(),
  rawWeightG: z.number(),
  finalWeightG: z.number(),
  portion: portionSchema,
  ingredients: z.array(
    z.object({
      id: z.uuid(),
      food: z.object({
        id: z.uuid(),
        name: z.string(),
        brand: z.string().nullable(),
        source: foodSourceSchema,
      }),
      grams: z.number(),
      nutrients: nutrientsSchema,
    }),
  ),
  /** Known sums over all ingredients (see `unknown`). */
  totals: nutrientsSchema,
  /** Per nutrient, ingredients without data; > 0 ⇒ that nutrient is null per 100 g. */
  unknown: unknownCounts,
  nutrientsPer100g: nutrientsSchema,
  nutrientsPerPortion: nutrientsSchema,
  createdAt: z.string(),
  updatedAt: z.string(),
});

export const recipeSummarySchema = z.object({
  id: z.uuid(),
  foodId: z.uuid(),
  name: z.string(),
  servings: z.number().int(),
  portionGrams: z.number(),
  energyKcalPerPortion: z.number().nullable(),
  ingredientCount: z.number().int(),
  updatedAt: z.string(),
});

export const recipeListSchema = z.object({ items: z.array(recipeSummarySchema) });

export type RecipeInput = z.infer<typeof recipeInputSchema>;
export type RecipeDetail = z.infer<typeof recipeDetailSchema>;
export type RecipeSummary = z.infer<typeof recipeSummarySchema>;
