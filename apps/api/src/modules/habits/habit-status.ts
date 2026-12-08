import { Prisma } from '../../generated/prisma/client';
import { MANUAL_HABITS, type DayStatus, type HabitKindName } from './habits.schemas';

/** What the diary and check-ins say about one day. */
export interface DayFacts {
  entries: number;
  /** Sum of known fiber values. */
  fiberKnownG: Prisma.Decimal;
  /** Entries without fiber data. */
  fiberUnknown: number;
  waterMl: number;
  checkins: ReadonlySet<HabitKindName>;
}

export interface HabitTargets {
  waterMl: number | null;
  fiberG: number | null;
}

export const isManual = (kind: HabitKindName) =>
  (MANUAL_HABITS as readonly string[]).includes(kind);

export function isAvailable(kind: HabitKindName, targets: HabitTargets | null): boolean {
  if (kind === 'water') return targets?.waterMl != null;
  if (kind === 'fiber') return targets?.fiberG != null;
  return true;
}

/**
 * Deterministic day status (ADR-0011). There is no "failed" state: a past day
 * without the habit is `not_done` (neutral), today is still `pending`, and
 * missing data is `no_data` (unknown ≠ zero) rather than a miss.
 */
export function dayStatus(
  kind: HabitKindName,
  facts: DayFacts,
  targets: HabitTargets | null,
  date: string,
  today: string,
): DayStatus {
  if (date > today) return 'upcoming';
  let met: boolean;
  switch (kind) {
    case 'log_day':
      met = facts.entries > 0;
      break;
    case 'water':
      if (targets?.waterMl == null) return 'no_data';
      met = facts.waterMl >= targets.waterMl;
      break;
    case 'fiber':
      if (targets?.fiberG == null) return 'no_data';
      // Known fiber alone may already reach the target; otherwise, if some
      // entries lack fiber data, the day is unknown rather than a miss.
      met = facts.fiberKnownG.gte(targets.fiberG);
      if (!met && facts.fiberUnknown > 0) return 'no_data';
      break;
    case 'vegetables':
    case 'movement':
      met = facts.checkins.has(kind);
      break;
  }
  if (met) return 'done';
  return date === today ? 'pending' : 'not_done';
}
