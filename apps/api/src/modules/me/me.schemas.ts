import { z } from 'zod';
import { isoDate } from '../../common/zod';
import { isValidTimezone } from '../../common/dates';
import { userSchema } from '../auth/auth.schemas';

export const profileInputSchema = z.object({
  birthDate: isoDate,
  sex: z.enum(['female', 'male']),
  heightCm: z.number().min(120).max(230),
  weightKg: z.number().min(35).max(300),
  activityLevel: z.enum(['sedentary', 'light', 'moderate', 'active', 'very_active']),
  goal: z.enum(['lose', 'maintain', 'gain']),
  weeklyRateKg: z.union([z.literal(0), z.literal(0.25), z.literal(0.5)]),
  timezone: z.string().refine(isValidTimezone, 'Invalid IANA timezone'),
});

export const profileSchema = profileInputSchema;

export const targetsSchema = z.object({
  energyKcal: z.number().int(),
  proteinG: z.number().int(),
  carbsG: z.number().int(),
  fatG: z.number().int(),
  fiberG: z.number().int(),
  waterMl: z.number().int(),
  method: z.string(),
  minimumApplied: z.boolean(),
});

export const meSchema = z.object({
  user: userSchema,
  profile: profileSchema.nullable(),
  targets: targetsSchema.nullable(),
});

export const profileResultSchema = z.object({
  profile: profileSchema,
  targets: targetsSchema,
  warnings: z.array(z.string()),
});

export type ProfileInput = z.infer<typeof profileInputSchema>;
export type ProfileDto = z.infer<typeof profileSchema>;
export type TargetsDto = z.infer<typeof targetsSchema>;
