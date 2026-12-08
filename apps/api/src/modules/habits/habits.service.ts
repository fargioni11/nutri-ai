import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { DateGuard } from '../../common/date-guard';
import { addDays, fromDbDate, toDbDate, todayIn } from '../../common/dates';
import { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { dayStatus, isAvailable, isManual, type DayFacts, type HabitTargets } from './habit-status';
import {
  CHECKIN_PAST_DAYS,
  DEFAULT_TARGET_DAYS,
  HABIT_KINDS,
  type HabitKindName,
  type HabitSettingDto,
  type HabitSettingInput,
  type HabitWeek,
} from './habits.schemas';

const D = Prisma.Decimal;
const WEEK = 7;

@Injectable()
export class HabitsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly dates: DateGuard,
  ) {}

  async week(userId: string, from: string): Promise<HabitWeek> {
    const to = addDays(from, WEEK - 1);
    const range = { gte: toDbDate(from), lte: toDbDate(to) };
    const [timezone, settings, targetsRow, entries, water, checkins] = await Promise.all([
      this.dates.timezoneOf(userId),
      this.prisma.habitSetting.findMany({ where: { userId } }),
      this.prisma.targets.findUnique({ where: { userId } }),
      this.prisma.diaryEntry.findMany({
        where: { userId, date: range },
        select: { date: true, fiberG: true },
      }),
      this.prisma.hydrationEntry.groupBy({
        by: ['date'],
        where: { userId, date: range },
        _sum: { amountMl: true },
      }),
      this.prisma.habitCheckin.findMany({ where: { userId, date: range } }),
    ]);
    const today = todayIn(timezone);
    const targets: HabitTargets | null = targetsRow
      ? { waterMl: targetsRow.waterMl, fiberG: targetsRow.fiberG }
      : null;

    const dates = Array.from({ length: WEEK }, (_, i) => addDays(from, i));
    const facts = new Map<string, DayFacts>(
      dates.map((d) => [
        d,
        { entries: 0, fiberKnownG: new D(0), fiberUnknown: 0, waterMl: 0, checkins: new Set() },
      ]),
    );
    for (const e of entries) {
      const f = facts.get(fromDbDate(e.date))!;
      f.entries += 1;
      if (e.fiberG === null) f.fiberUnknown += 1;
      else f.fiberKnownG = f.fiberKnownG.add(e.fiberG);
    }
    for (const w of water) facts.get(fromDbDate(w.date))!.waterMl = w._sum.amountMl ?? 0;
    for (const c of checkins) {
      (facts.get(fromDbDate(c.date))!.checkins as Set<HabitKindName>).add(c.kind);
    }

    const byKind = new Map(settings.map((s) => [s.kind, s]));
    return {
      from,
      to,
      today,
      habits: HABIT_KINDS.map((kind) => {
        const setting = byKind.get(kind);
        const available = isAvailable(kind, targets);
        const days = dates.map((date) => ({
          date,
          status: dayStatus(kind, facts.get(date)!, targets, date, today),
        }));
        const doneCount = days.filter((d) => d.status === 'done').length;
        const targetDays = setting?.targetDays ?? DEFAULT_TARGET_DAYS[kind];
        return {
          kind,
          mode: isManual(kind) ? ('manual' as const) : ('auto' as const),
          available,
          active: available && (setting?.active ?? false),
          targetDays,
          days,
          doneCount,
          reached: doneCount >= targetDays,
        };
      }),
    };
  }

  async configure(
    userId: string,
    kind: HabitKindName,
    input: HabitSettingInput,
  ): Promise<HabitSettingDto> {
    if (input.active) {
      const targets = await this.prisma.targets.findUnique({ where: { userId } });
      const available = isAvailable(
        kind,
        targets ? { waterMl: targets.waterMl, fiberG: targets.fiberG } : null,
      );
      if (!available) {
        throw new AppError(422, 'HABIT_UNAVAILABLE', 'Complete your profile to get this target');
      }
    }
    const row = await this.prisma.habitSetting.upsert({
      where: { userId_kind: { userId, kind } },
      create: { userId, kind, ...input },
      update: input,
    });
    return { kind: row.kind, active: row.active, targetDays: row.targetDays };
  }

  /** Idempotent manual check-in (or removal) for [date]. */
  async setCheckin(
    userId: string,
    kind: HabitKindName,
    date: string,
    done: boolean,
  ): Promise<void> {
    if (!isManual(kind)) {
      throw new AppError(422, 'HABIT_NOT_MANUAL', 'This habit is computed from your diary');
    }
    await this.dates.assertLoggable(userId, date);
    const today = todayIn(await this.dates.timezoneOf(userId));
    if (date < addDays(today, -CHECKIN_PAST_DAYS)) {
      throw new AppError(422, 'DATE_OUT_OF_RANGE', 'Check-ins are limited to the last weeks');
    }
    const key = { userId, kind, date: toDbDate(date) };
    if (done) {
      await this.prisma.habitCheckin.upsert({
        where: { userId_kind_date: key },
        create: key,
        update: {},
      });
    } else {
      await this.prisma.habitCheckin.deleteMany({ where: key });
    }
  }
}
