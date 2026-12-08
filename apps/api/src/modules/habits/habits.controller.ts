import { Body, Controller, Delete, Get, HttpCode, Param, Put, Query } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiBody,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiParam,
  ApiQuery,
  ApiTags,
} from '@nestjs/swagger';
import { isoDate, jsonSchema, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import {
  HABIT_KINDS,
  habitKindParam,
  habitSettingInputSchema,
  habitSettingSchema,
  habitsQuerySchema,
  habitWeekSchema,
  type HabitKindName,
  type HabitSettingInput,
} from './habits.schemas';
import { HabitsService } from './habits.service';

@ApiTags('habits')
@ApiBearerAuth()
@Controller('v1/habits')
export class HabitsController {
  constructor(private readonly habits: HabitsService) {}

  @Get()
  @ApiQuery({ name: 'from', example: '2026-12-07', description: 'First day of the 7-day week' })
  @ApiOkResponse({ schema: jsonSchema(habitWeekSchema) })
  week(@UserId() userId: string, @Query(new ZodPipe(habitsQuerySchema)) q: { from: string }) {
    return this.habits.week(userId, q.from);
  }

  @Put(':kind')
  @ApiParam({ name: 'kind', enum: HABIT_KINDS })
  @ApiBody({ schema: jsonSchema(habitSettingInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(habitSettingSchema) })
  configure(
    @UserId() userId: string,
    @Param('kind', new ZodPipe(habitKindParam)) kind: HabitKindName,
    @Body(new ZodPipe(habitSettingInputSchema)) body: HabitSettingInput,
  ) {
    return this.habits.configure(userId, kind, body);
  }

  @Put(':kind/checkins/:date')
  @HttpCode(204)
  @ApiParam({ name: 'kind', enum: HABIT_KINDS })
  @ApiNoContentResponse()
  async checkIn(
    @UserId() userId: string,
    @Param('kind', new ZodPipe(habitKindParam)) kind: HabitKindName,
    @Param('date', new ZodPipe(isoDate)) date: string,
  ) {
    await this.habits.setCheckin(userId, kind, date, true);
  }

  @Delete(':kind/checkins/:date')
  @HttpCode(204)
  @ApiParam({ name: 'kind', enum: HABIT_KINDS })
  @ApiNoContentResponse()
  async uncheck(
    @UserId() userId: string,
    @Param('kind', new ZodPipe(habitKindParam)) kind: HabitKindName,
    @Param('date', new ZodPipe(isoDate)) date: string,
  ) {
    await this.habits.setCheckin(userId, kind, date, false);
  }
}
