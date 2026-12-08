import { Body, Controller, Delete, Get, HttpCode, Param, Patch, Post, Res } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiBody,
  ApiOkResponse,
  ApiTags,
} from '@nestjs/swagger';
import type { Response } from 'express';
import { LocaleService } from '../../common/locale';
import { isoDate, jsonSchema, uuid, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import {
  createEntrySchema,
  daySummarySchema,
  diaryEntrySchema,
  updateEntrySchema,
  type CreateEntryInput,
  type UpdateEntryInput,
} from './diary.schemas';
import { DiaryService } from './diary.service';

@ApiTags('diary')
@ApiBearerAuth()
@Controller('v1/diary')
export class DiaryController {
  constructor(
    private readonly diary: DiaryService,
    private readonly locale: LocaleService,
  ) {}

  @Post('entries')
  @ApiBody({ schema: jsonSchema(createEntrySchema) })
  @ApiCreatedResponse({
    schema: jsonSchema(diaryEntrySchema),
    description: 'Created',
  })
  @ApiOkResponse({
    schema: jsonSchema(diaryEntrySchema),
    description: 'Idempotent replay: clientId already existed',
  })
  async create(
    @UserId() userId: string,
    @Body(new ZodPipe(createEntrySchema)) body: CreateEntryInput,
    @Res({ passthrough: true }) res: Response,
  ) {
    const [entry, created] = await this.diary.create(
      userId,
      body,
      await this.locale.forUser(userId),
    );
    res.status(created ? 201 : 200);
    return entry;
  }

  @Patch('entries/:id')
  @ApiBody({ schema: jsonSchema(updateEntrySchema) })
  @ApiOkResponse({ schema: jsonSchema(diaryEntrySchema) })
  async update(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
    @Body(new ZodPipe(updateEntrySchema)) body: UpdateEntryInput,
  ) {
    return this.diary.update(userId, id, body, await this.locale.forUser(userId));
  }

  @Delete('entries/:id')
  @HttpCode(204)
  async remove(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
  ): Promise<void> {
    await this.diary.remove(userId, id);
  }

  @Get('days/:date')
  @ApiOkResponse({ schema: jsonSchema(daySummarySchema) })
  async day(@UserId() userId: string, @Param('date', new ZodPipe(isoDate)) date: string) {
    return this.diary.day(userId, date, await this.locale.forUser(userId));
  }
}
