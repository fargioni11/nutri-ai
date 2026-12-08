import { z } from 'zod';
import { isoDate } from '../../common/zod';

export const HABIT_KINDS = ['log_day', 'water', 'fiber', 'vegetables', 'movement'] as const;
export const MANUAL_HABITS = ['vegetables', 'movement'] as const;
export const DAY_STATUSES = ['done', 'not_done', 'pending', 'no_data', 'upcoming'] as const;
/** How far back a manual check-in can be added or removed. */
export const CHECKIN_PAST_DAYS = 31;

export type HabitKindName = (typeof HABIT_KINDS)[number];
export type DayStatus = (typeof DAY_STATUSES)[number];

/** Gentle defaults: a few days a week, never "every day". */
export const DEFAULT_TARGET_DAYS: Record<HabitKindName, number> = {
  log_day: 5,
  water: 4,
  fiber: 3,
  vegetables: 4,
  movement: 3,
};

export const habitKindParam = z.enum(HABIT_KINDS);

export const habitsQuerySchema = z.object({ from: isoDate });

export const habitSettingInputSchema = z.object({
  active: z.boolean(),
  targetDays: z.number().int().min(1).max(7),
});

export const habitSettingSchema = z.object({
  kind: z.enum(HABIT_KINDS),
  active: z.boolean(),
  targetDays: z.number().int(),
});

export const habitWeekSchema = z.object({
  from: z.string(),
  to: z.string(),
  today: z.string(),
  habits: z.array(
    z.object({
      kind: z.enum(HABIT_KINDS),
      mode: z.enum(['auto', 'manual']),
      /** False when the user has no target for it yet (e.g. water without profile). */
      available: z.boolean(),
      active: z.boolean(),
      targetDays: z.number().int(),
      days: z.array(z.object({ date: z.string(), status: z.enum(DAY_STATUSES) })),
      doneCount: z.number().int(),
      reached: z.boolean(),
    }),
  ),
});

export type HabitSettingInput = z.infer<typeof habitSettingInputSchema>;
export type HabitSettingDto = z.infer<typeof habitSettingSchema>;
export type HabitWeek = z.infer<typeof habitWeekSchema>;
