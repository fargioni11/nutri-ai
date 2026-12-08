import { z } from 'zod';
import { isoDate, uuid } from '../../common/zod';
import { foodSourceSchema, nutrientsSchema, portionSchema } from '../foods/foods.schemas';
import { targetsSchema } from '../me/me.schemas';

export const MEAL_TYPES = ['breakfast', 'lunch', 'dinner', 'snack'] as const;
export const ORIGINS = [
  'search',
  'barcode',
  'manual',
  'ai_photo',
  'ai_text',
  'recipe',
  'plan',
] as const;

const amount = z.object({
  grams: z.number().min(0.01).max(5000).optional(),
  portionId: uuid.optional(),
  quantity: z.number().min(0.01).max(50).optional(),
});

function checkAmount(v: z.infer<typeof amount>, ctx: z.RefinementCtx, required: boolean) {
  const byGrams = v.grams !== undefined;
  const byPortion = v.portionId !== undefined || v.quantity !== undefined;
  if (byGrams && byPortion) {
    ctx.addIssue({
      code: 'custom',
      path: ['grams'],
      message: 'Use either grams or portionId+quantity, not both',
    });
  } else if (byPortion && (v.portionId === undefined || v.quantity === undefined)) {
    ctx.addIssue({
      code: 'custom',
      path: ['quantity'],
      message: 'portionId and quantity go together',
    });
  } else if (required && !byGrams && !byPortion) {
    ctx.addIssue({
      code: 'custom',
      path: ['grams'],
      message: 'grams or portionId+quantity is required',
    });
  }
}

export const createEntrySchema = amount
  .extend({
    clientId: uuid,
    date: isoDate,
    mealType: z.enum(MEAL_TYPES),
    foodId: uuid,
    origin: z.enum(ORIGINS).default('search'),
  })
  .superRefine((v, ctx) => checkAmount(v, ctx, true));

export const updateEntrySchema = amount
  .extend({ mealType: z.enum(MEAL_TYPES).optional() })
  .superRefine((v, ctx) => checkAmount(v, ctx, false));

export const diaryEntrySchema = z.object({
  id: z.uuid(),
  clientId: z.uuid(),
  date: z.string(),
  mealType: z.enum(MEAL_TYPES),
  origin: z.enum(ORIGINS),
  food: z.object({
    id: z.uuid(),
    name: z.string(),
    brand: z.string().nullable(),
    source: foodSourceSchema,
  }),
  grams: z.number(),
  portion: portionSchema.nullable(),
  quantity: z.number().nullable(),
  nutrients: nutrientsSchema,
  createdAt: z.string(),
});

export const unknownCounts = z.object({
  energyKcal: z.number().int(),
  proteinG: z.number().int(),
  carbsG: z.number().int(),
  fatG: z.number().int(),
  fiberG: z.number().int(),
  sugarG: z.number().int(),
  saturatedFatG: z.number().int(),
  sodiumMg: z.number().int(),
});

export const waterEntrySchema = z.object({
  id: z.uuid(),
  clientId: z.uuid(),
  date: z.string(),
  amountMl: z.number().int(),
  createdAt: z.string(),
});

export const daySummarySchema = z.object({
  date: z.string(),
  targets: targetsSchema.nullable(),
  totals: nutrientsSchema,
  unknown: unknownCounts,
  meals: z.array(
    z.object({
      mealType: z.enum(MEAL_TYPES),
      totals: nutrientsSchema,
      entries: z.array(diaryEntrySchema),
    }),
  ),
  water: z.object({
    totalMl: z.number().int(),
    targetMl: z.number().int().nullable(),
    entries: z.array(waterEntrySchema),
  }),
});

export type CreateEntryInput = z.infer<typeof createEntrySchema>;
export type UpdateEntryInput = z.infer<typeof updateEntrySchema>;
export type DiaryEntryDto = z.infer<typeof diaryEntrySchema>;
export type DaySummary = z.infer<typeof daySummarySchema>;
