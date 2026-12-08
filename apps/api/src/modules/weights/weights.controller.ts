import { Body, Controller, Get, Param, Put, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiBody, ApiOkResponse, ApiQuery, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { AppError } from '../../common/app-error';
import { DateGuard } from '../../common/date-guard';
import { addDays, fromDbDate, todayIn, toDbDate } from '../../common/dates';
import { isoDate, jsonSchema, ZodPipe } from '../../common/zod';
import type { WeightEntry } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { UserId } from '../auth/auth.decorators';

const putWeightSchema = z.object({
  weightKg: z.number().min(35).max(300),
  /** `health` only for values imported from Apple Health / Health Connect (ADR-0016). */
  source: z.enum(['manual', 'health']).default('manual'),
});
const rangeSchema = z.object({ from: isoDate.optional(), to: isoDate.optional() });
export const weightSchema = z.object({
  id: z.uuid(),
  date: z.string(),
  weightKg: z.number(),
  source: z.enum(['manual', 'health']),
});

export const toWeightDto = (w: WeightEntry) => ({
  id: w.id,
  date: fromDbDate(w.date),
  weightKg: w.weightKg.toNumber(),
  source: w.source,
});

@ApiTags('weights')
@ApiBearerAuth()
@Controller('v1/weights')
export class WeightsController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly dates: DateGuard,
  ) {}

  @Put(':date')
  @ApiBody({ schema: jsonSchema(putWeightSchema) })
  @ApiOkResponse({ schema: jsonSchema(weightSchema) })
  async put(
    @UserId() userId: string,
    @Param('date', new ZodPipe(isoDate)) date: string,
    @Body(new ZodPipe(putWeightSchema)) body: z.infer<typeof putWeightSchema>,
  ) {
    await this.dates.assertLoggable(userId, date);
    const w = await this.prisma.weightEntry.upsert({
      where: { userId_date: { userId, date: toDbDate(date) } },
      update: { weightKg: body.weightKg, source: body.source },
      create: { userId, date: toDbDate(date), weightKg: body.weightKg, source: body.source },
    });
    return toWeightDto(w);
  }

  @Get()
  @ApiQuery({ name: 'from', required: false })
  @ApiQuery({ name: 'to', required: false })
  @ApiOkResponse({ schema: jsonSchema(z.object({ items: z.array(weightSchema) })) })
  async list(
    @UserId() userId: string,
    @Query(new ZodPipe(rangeSchema)) q: z.infer<typeof rangeSchema>,
  ) {
    const to = q.to ?? todayIn(await this.dates.timezoneOf(userId));
    const from = q.from ?? addDays(to, -90);
    if (from > to) throw AppError.validation([{ field: 'from', message: 'from must be <= to' }]);
    if (addDays(from, 731) < to)
      throw AppError.validation([{ field: 'from', message: 'Range max 2 years' }]);
    const items = await this.prisma.weightEntry.findMany({
      where: { userId, date: { gte: toDbDate(from), lte: toDbDate(to) } },
      orderBy: { date: 'asc' },
    });
    return { items: items.map(toWeightDto) };
  }
}
