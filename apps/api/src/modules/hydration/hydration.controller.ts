import { Body, Controller, Delete, HttpCode, Param, Post, Res } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiBody,
  ApiOkResponse,
  ApiTags,
} from '@nestjs/swagger';
import type { Response } from 'express';
import { z } from 'zod';
import { AppError } from '../../common/app-error';
import { DateGuard } from '../../common/date-guard';
import { fromDbDate, toDbDate } from '../../common/dates';
import { isoDate, jsonSchema, uuid, ZodPipe } from '../../common/zod';
import type { HydrationEntry } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { UserId } from '../auth/auth.decorators';
import { waterEntrySchema } from '../diary/diary.schemas';

const createHydrationSchema = z.object({
  clientId: uuid,
  date: isoDate,
  amountMl: z.number().int().min(1).max(3000),
});
type CreateHydration = z.infer<typeof createHydrationSchema>;

const toDto = (w: HydrationEntry) => ({
  id: w.id,
  clientId: w.clientId,
  date: fromDbDate(w.date),
  amountMl: w.amountMl,
  createdAt: w.createdAt.toISOString(),
});

@ApiTags('hydration')
@ApiBearerAuth()
@Controller('v1/hydration')
export class HydrationController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly dates: DateGuard,
  ) {}

  @Post('entries')
  @ApiBody({ schema: jsonSchema(createHydrationSchema) })
  @ApiCreatedResponse({ schema: jsonSchema(waterEntrySchema) })
  @ApiOkResponse({
    schema: jsonSchema(waterEntrySchema),
    description: 'Idempotent replay: clientId already existed',
  })
  async create(
    @UserId() userId: string,
    @Body(new ZodPipe(createHydrationSchema)) body: CreateHydration,
    @Res({ passthrough: true }) res: Response,
  ) {
    const key = { userId_clientId: { userId, clientId: body.clientId } };
    const existing = await this.prisma.hydrationEntry.findUnique({ where: key });
    if (existing) {
      res.status(200);
      return toDto(existing);
    }
    await this.dates.assertLoggable(userId, body.date);
    const created = await this.prisma.hydrationEntry.upsert({
      where: key,
      update: {},
      create: {
        userId,
        clientId: body.clientId,
        date: toDbDate(body.date),
        amountMl: body.amountMl,
      },
    });
    res.status(201);
    return toDto(created);
  }

  @Delete('entries/:id')
  @HttpCode(204)
  async remove(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
  ): Promise<void> {
    const { count } = await this.prisma.hydrationEntry.deleteMany({ where: { id, userId } });
    if (count === 0) throw AppError.notFound('ENTRY_NOT_FOUND', 'Hydration entry not found');
  }
}
