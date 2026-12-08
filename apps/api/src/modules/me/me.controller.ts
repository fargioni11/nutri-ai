import { Body, Controller, Delete, Get, Header, HttpCode, Put, Res } from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { Response } from 'express';
import { ApiBearerAuth, ApiBody, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { jsonSchema, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import { meSchema, profileInputSchema, profileResultSchema, type ProfileInput } from './me.schemas';
import { DataExportService, dataExportSchema } from './data-export';
import { MeService } from './me.service';

@ApiTags('me')
@ApiBearerAuth()
@Controller('v1/me')
export class MeController {
  constructor(
    private readonly me: MeService,
    private readonly dataExport: DataExportService,
  ) {}

  @Get()
  @ApiOkResponse({ schema: jsonSchema(meSchema) })
  get(@UserId() userId: string) {
    return this.me.getMe(userId);
  }

  @Put('profile')
  @ApiBody({ schema: jsonSchema(profileInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(profileResultSchema) })
  upsertProfile(
    @UserId() userId: string,
    @Body(new ZodPipe(profileInputSchema)) body: ProfileInput,
  ) {
    return this.me.upsertProfile(userId, body);
  }

  /** All personal data as a JSON download (ADR-0014). Heavy: own tight limit. */
  @Get('export')
  @Throttle({ default: { limit: 3, ttl: 60_000 } })
  @Header('Cache-Control', 'no-store')
  @ApiOkResponse({ schema: jsonSchema(dataExportSchema) })
  async export(@UserId() userId: string, @Res({ passthrough: true }) res: Response) {
    const data = await this.dataExport.build(userId);
    const day = data.generatedAt.slice(0, 10);
    res.setHeader('Content-Disposition', `attachment; filename="nutri-ai-export-${day}.json"`);
    return data;
  }

  @Delete()
  @HttpCode(204)
  async delete(@UserId() userId: string): Promise<void> {
    await this.me.deleteAccount(userId);
  }
}
