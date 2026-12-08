import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiQuery, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { DateGuard } from '../../common/date-guard';
import { addDays, fromDbDate, todayIn, toDbDate } from '../../common/dates';
import { ZodPipe } from '../../common/zod';
import { PrismaService } from '../../prisma/prisma.service';
import { UserId } from '../auth/auth.decorators';
import { toTargetsDto } from '../me/me.service';
import { toWeightDto } from '../weights/weights.controller';

const querySchema = z.object({
  days: z.enum(['7', '30', '90']).default('7').transform(Number),
});

const round1 = (v: { toNumber(): number } | null | undefined) =>
  v === null || v === undefined ? 0 : Math.round(v.toNumber() * 10) / 10;

@ApiTags('progress')
@ApiBearerAuth()
@Controller('v1/progress')
export class ProgressController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly dates: DateGuard,
  ) {}

  /** Daily known totals for charts (unknown values are excluded, not counted as zero). */
  @Get()
  @ApiQuery({ name: 'days', required: false, enum: ['7', '30', '90'] })
  async get(@UserId() userId: string, @Query(new ZodPipe(querySchema)) q: { days: number }) {
    const to = todayIn(await this.dates.timezoneOf(userId));
    const from = addDays(to, -(q.days - 1));
    const range = { gte: toDbDate(from), lte: toDbDate(to) };
    const [food, water, weights, targets] = await Promise.all([
      this.prisma.diaryEntry.groupBy({
        by: ['date'],
        where: { userId, date: range },
        _sum: { energyKcal: true, proteinG: true, carbsG: true, fatG: true },
      }),
      this.prisma.hydrationEntry.groupBy({
        by: ['date'],
        where: { userId, date: range },
        _sum: { amountMl: true },
      }),
      this.prisma.weightEntry.findMany({
        where: { userId, date: range },
        orderBy: { date: 'asc' },
      }),
      this.prisma.targets.findUnique({ where: { userId } }),
    ]);
    const foodBy = new Map(food.map((f) => [fromDbDate(f.date), f._sum]));
    const waterBy = new Map(water.map((w) => [fromDbDate(w.date), w._sum.amountMl ?? 0]));
    const days = Array.from({ length: q.days }, (_, i) => {
      const date = addDays(from, i);
      const s = foodBy.get(date);
      return {
        date,
        energyKcal: Math.round(s?.energyKcal?.toNumber() ?? 0),
        proteinG: round1(s?.proteinG),
        carbsG: round1(s?.carbsG),
        fatG: round1(s?.fatG),
        waterMl: waterBy.get(date) ?? 0,
      };
    });
    return {
      from,
      to,
      days,
      weights: weights.map(toWeightDto),
      targets: targets ? toTargetsDto(targets) : null,
    };
  }
}
