import { z } from 'zod';

const nutrientValue = (max: number) => z.number().min(0).max(max).nullable();

/** Per-100 g limits: physically impossible values are rejected (e.g. > 100 g of macro per 100 g). */
export const nutrientsInputSchema = z
  .object({
    energyKcal: z.number().min(0).max(900),
    proteinG: nutrientValue(100).default(null),
    carbsG: nutrientValue(100).default(null),
    fatG: nutrientValue(100).default(null),
    fiberG: nutrientValue(100).default(null),
    sugarG: nutrientValue(100).default(null),
    saturatedFatG: nutrientValue(100).default(null),
    sodiumMg: nutrientValue(40000).default(null),
  })
  .superRefine((n, ctx) => {
    const macros = (n.proteinG ?? 0) + (n.carbsG ?? 0) + (n.fatG ?? 0);
    if (macros > 100)
      ctx.addIssue({ code: 'custom', message: 'Macronutrients exceed 100 g per 100 g' });
    if (n.sugarG !== null && n.carbsG !== null && n.sugarG > n.carbsG) {
      ctx.addIssue({
        code: 'custom',
        path: ['sugarG'],
        message: 'Sugar cannot exceed carbohydrates',
      });
    }
    if (n.saturatedFatG !== null && n.fatG !== null && n.saturatedFatG > n.fatG) {
      ctx.addIssue({
        code: 'custom',
        path: ['saturatedFatG'],
        message: 'Saturated fat cannot exceed fat',
      });
    }
  });

export const createFoodSchema = z.object({
  name: z.string().trim().min(2).max(120),
  brand: z.string().trim().min(1).max(80).optional(),
  barcode: z
    .string()
    .regex(/^\d{8,14}$/, 'Barcode must be 8–14 digits')
    .optional(),
  nutrientsPer100g: nutrientsInputSchema,
  portions: z
    .array(z.object({ label: z.string().trim().min(1).max(60), grams: z.number().gt(0).max(5000) }))
    .max(10)
    .default([]),
});

export const searchQuerySchema = z.object({
  q: z.string().trim().max(80).default(''),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  cursor: z
    .string()
    .regex(/^\d{1,5}$/)
    .optional(),
});

const nutrients = z.object({
  energyKcal: z.number().nullable(),
  proteinG: z.number().nullable(),
  carbsG: z.number().nullable(),
  fatG: z.number().nullable(),
  fiberG: z.number().nullable(),
  sugarG: z.number().nullable(),
  saturatedFatG: z.number().nullable(),
  sodiumMg: z.number().nullable(),
});
export const nutrientsSchema = nutrients;

export const foodSourceSchema = z.object({
  code: z.enum(['SYNTHETIC_DEMO', 'USDA_FDC', 'OFF', 'USER', 'RECIPE']),
  label: z.string(),
  reference: z.string().nullable(),
  isSynthetic: z.boolean(),
});

export const portionSchema = z.object({ id: z.uuid(), label: z.string(), grams: z.number() });

export const foodSummarySchema = z.object({
  id: z.uuid(),
  name: z.string(),
  brand: z.string().nullable(),
  state: z.enum(['raw', 'cooked', 'prepared', 'packaged']).nullable(),
  source: foodSourceSchema,
  energyKcalPer100g: z.number().nullable(),
  defaultPortion: portionSchema.nullable(),
});

export const foodDetailSchema = foodSummarySchema.extend({
  barcode: z.string().nullable(),
  nutrientsPer100g: nutrients,
  portions: z.array(portionSchema),
});

export const foodPageSchema = z.object({
  items: z.array(foodSummarySchema),
  nextCursor: z.string().nullable(),
});

export type CreateFoodInput = z.infer<typeof createFoodSchema>;
export type SearchQuery = z.infer<typeof searchQuerySchema>;
export type FoodSummary = z.infer<typeof foodSummarySchema>;
export type FoodDetail = z.infer<typeof foodDetailSchema>;
export type FoodSource = z.infer<typeof foodSourceSchema>;
