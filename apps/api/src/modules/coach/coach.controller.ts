import { Body, Controller, Delete, Get, HttpCode, Param, Post, Put } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiBody,
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiTags,
} from '@nestjs/swagger';
import { LocaleService } from '../../common/locale';
import { jsonSchema, uuid, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import {
  coachMessageInputSchema,
  coachReplySchema,
  coachSettingsInputSchema,
  coachSettingsSchema,
  memoryInputSchema,
  memoryItemSchema,
  type CoachMessageInput,
} from './coach.schemas';
import { CoachService } from './coach.service';

/** Wellness coach (ADR-0013). Never logs messages, context or replies. */
@ApiTags('coach')
@ApiBearerAuth()
@Controller('v1/coach')
export class CoachController {
  constructor(
    private readonly coach: CoachService,
    private readonly locale: LocaleService,
  ) {}

  /** Stateless turn: the app sends up to 6 previous turns; nothing is stored. */
  @Post('messages')
  @HttpCode(200)
  @ApiBody({ schema: jsonSchema(coachMessageInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(coachReplySchema) })
  async message(
    @UserId() userId: string,
    @Body(new ZodPipe(coachMessageInputSchema)) body: CoachMessageInput,
  ) {
    const locale = body.locale ?? (await this.locale.forUser(userId));
    return this.coach.message(userId, body, locale);
  }

  @Get('settings')
  @ApiOkResponse({ schema: jsonSchema(coachSettingsSchema) })
  settings(@UserId() userId: string) {
    return this.coach.settings(userId);
  }

  /** `memoryEnabled: false` deletes every memory note. */
  @Put('settings')
  @ApiBody({ schema: jsonSchema(coachSettingsInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(coachSettingsSchema) })
  update(
    @UserId() userId: string,
    @Body(new ZodPipe(coachSettingsInputSchema)) body: { memoryEnabled: boolean },
  ) {
    return this.coach.setMemoryEnabled(userId, body.memoryEnabled);
  }

  @Post('memory')
  @ApiBody({ schema: jsonSchema(memoryInputSchema) })
  @ApiCreatedResponse({ schema: jsonSchema(memoryItemSchema) })
  addMemory(
    @UserId() userId: string,
    @Body(new ZodPipe(memoryInputSchema)) body: { text: string },
  ) {
    return this.coach.addMemory(userId, body.text);
  }

  @Delete('memory')
  @HttpCode(204)
  @ApiNoContentResponse()
  async clearMemory(@UserId() userId: string) {
    await this.coach.clearMemory(userId);
  }

  @Delete('memory/:id')
  @HttpCode(204)
  @ApiNoContentResponse()
  async removeMemory(@UserId() userId: string, @Param('id', new ZodPipe(uuid)) id: string) {
    await this.coach.removeMemory(userId, id);
  }
}
