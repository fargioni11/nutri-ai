import { z } from 'zod';
import { isoDate, uuid } from '../../common/zod';
import { diaryEntrySchema, MEAL_TYPES, unknownCounts } from '../diary/diary.schemas';
import { foodSourceSchema, nutrientsSchema, portionSchema } from '../foods/foods.schemas';
import { targetsSchema } from '../me/me.schemas';

export const PLAN_MAX_DAYS = 14;
export const PLAN_PAST_DAYS = 31;
export const PLAN_FUTURE_DAYS = 120;
export const PLAN_MAX_ENTRIES_PER_DAY = 40;

export const planQuerySchema = z.object({
  from: isoDate,
  days: z.coerce.number().int().min(1).max(PLAN_MAX_DAYS).default(7),
});

/** Full state of a planned item; amount in grams OR portion × quantity. */
export const planEntryInputSchema = z
  .object({
    date: isoDate,
    mealType: z.enum(MEAL_TYPES),
    foodId: uuid,
    grams: z.number().min(0.01).max(5000).optional(),
    portionId: uuid.optional(),
    quantity: z.number().min(0.01).max(50).optional(),
  })
  .superRefine((v, ctx) => {
    const byGrams = v.grams !== undefined;
    const byPortion = v.portionId !== undefined && v.quantity !== undefined;
    const partial = (v.portionId === undefined) !== (v.quantity === undefined);
    if (partial) {
      ctx.addIssue({
        code: 'custom',
        path: ['quantity'],
        message: 'portionId and quantity go together',
      });
    } else if (byGrams === byPortion) {
      ctx.addIssue({
        code: 'custom',
        path: ['grams'],
        message: 'Use either grams or portionId+quantity',
      });
    }
  });

export const planShoppingSchema = z.object({
  /** Device-generated; a retried request is applied once. */
  requestId: uuid,
  from: isoDate,
  days: z.number().int().min(1).max(PLAN_MAX_DAYS),
});

export const planEntrySchema = z.object({
  id: z.uuid(),
  date: z.string(),
  mealType: z.enum(MEAL_TYPES),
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
  /** Diary entry created from this item, if it was logged and still exists. */
  diaryEntryId: z.uuid().nullable(),
});

export const planDaySchema = z.object({
  date: z.string(),
  totals: nutrientsSchema,
  unknown: unknownCounts,
  entries: z.array(planEntrySchema),
});

export const planRangeSchema = z.object({
  from: z.string(),
  to: z.string(),
  targets: targetsSchema.nullable(),
  days: z.array(planDaySchema),
});

export const planLogResultSchema = z.object({
  entry: planEntrySchema,
  diaryEntry: diaryEntrySchema,
});

export type PlanQuery = z.infer<typeof planQuerySchema>;
export type PlanEntryInput = z.infer<typeof planEntryInputSchema>;
export type PlanShoppingInput = z.infer<typeof planShoppingSchema>;
export type PlanEntryDto = z.infer<typeof planEntrySchema>;
export type PlanRange = z.infer<typeof planRangeSchema>;
export type PlanLogResult = z.infer<typeof planLogResultSchema>;
