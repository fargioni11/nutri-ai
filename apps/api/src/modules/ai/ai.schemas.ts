import { z } from 'zod';
import { foodSummarySchema } from '../foods/foods.schemas';

export const PREPARATIONS = [
  'raw',
  'cooked',
  'fried',
  'baked',
  'grilled',
  'boiled',
  'unknown',
] as const;
export const AI_WARNINGS = [
  'NO_FOOD_DETECTED',
  'POSSIBLE_HIDDEN_FAT',
  'LOW_IMAGE_QUALITY',
] as const;

/**
 * Schema the MODEL must satisfy. Deliberately has no nutrient fields: models never
 * provide calories. Anything else in the output is stripped.
 */
export const modelOutputSchema = z.object({
  items: z
    .array(
      z.object({
        label: z.string().min(1).max(80),
        preparation: z.enum(PREPARATIONS),
        confidence: z.enum(['low', 'medium', 'high']),
        portionGrams: z.object({
          min: z.number().min(1).max(2000),
          suggested: z.number().min(1).max(2000),
          max: z.number().min(1).max(2000),
        }),
      }),
    )
    .max(8),
  warnings: z.array(z.string().max(40)).max(5).default([]),
});
export type ModelOutput = z.infer<typeof modelOutputSchema>;

/** Same shape as a plain JSON schema for providers' structured-output features. */
export const MODEL_OUTPUT_JSON_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['items', 'warnings'],
  properties: {
    items: {
      type: 'array',
      maxItems: 8,
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['label', 'preparation', 'confidence', 'portionGrams'],
        properties: {
          label: { type: 'string' },
          preparation: { type: 'string', enum: [...PREPARATIONS] },
          confidence: { type: 'string', enum: ['low', 'medium', 'high'] },
          portionGrams: {
            type: 'object',
            additionalProperties: false,
            required: ['min', 'suggested', 'max'],
            properties: {
              min: { type: 'number' },
              suggested: { type: 'number' },
              max: { type: 'number' },
            },
          },
        },
      },
    },
    warnings: { type: 'array', items: { type: 'string' } },
  },
} as const;

export const textAnalysisSchema = z.object({
  text: z.string().trim().min(2).max(500),
  locale: z.enum(['es-AR', 'en']).optional(),
});

export const mealAnalysisSchema = z.object({
  analysisId: z.uuid(),
  provider: z.string(),
  isSimulated: z.boolean(),
  candidates: z.array(
    z.object({
      label: z.string(),
      preparation: z.enum(PREPARATIONS).nullable(),
      confidence: z.enum(['low', 'medium', 'high']),
      portionGrams: z.object({ min: z.number(), max: z.number(), suggested: z.number() }),
      matches: z.array(foodSummarySchema),
    }),
  ),
  warnings: z.array(z.string()),
});
export type MealAnalysis = z.infer<typeof mealAnalysisSchema>;
