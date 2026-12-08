import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Post,
  Put,
  Query,
  Res,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiBody,
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiQuery,
  ApiTags,
} from '@nestjs/swagger';
import type { Response } from 'express';
import { LocaleService } from '../../common/locale';
import { jsonSchema, uuid, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import { shoppingListSchema } from '../shopping/shopping.schemas';
import {
  PLAN_MAX_DAYS,
  planEntryInputSchema,
  planEntrySchema,
  planLogResultSchema,
  planQuerySchema,
  planRangeSchema,
  planShoppingSchema,
  type PlanEntryInput,
  type PlanQuery,
  type PlanShoppingInput,
} from './plan.schemas';
import { PlanService } from './plan.service';

@ApiTags('plan')
@ApiBearerAuth()
@Controller('v1/plan')
export class PlanController {
  constructor(
    private readonly plan: PlanService,
    private readonly locale: LocaleService,
  ) {}

  @Get()
  @ApiQuery({ name: 'from', example: '2026-12-07' })
  @ApiQuery({ name: 'days', required: false, description: `1–${PLAN_MAX_DAYS}, default 7` })
  @ApiOkResponse({ schema: jsonSchema(planRangeSchema) })
  async range(@UserId() userId: string, @Query(new ZodPipe(planQuerySchema)) q: PlanQuery) {
    return this.plan.range(userId, q.from, q.days, await this.locale.forUser(userId));
  }

  @Put('entries/:id')
  @ApiBody({ schema: jsonSchema(planEntryInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(planEntrySchema) })
  async upsert(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
    @Body(new ZodPipe(planEntryInputSchema)) body: PlanEntryInput,
  ) {
    return this.plan.upsert(userId, id, body, await this.locale.forUser(userId));
  }

  @Delete('entries/:id')
  @HttpCode(204)
  @ApiNoContentResponse()
  async remove(@UserId() userId: string, @Param('id', new ZodPipe(uuid)) id: string) {
    await this.plan.remove(userId, id);
  }

  @Post('entries/:id/log')
  @ApiCreatedResponse({
    schema: jsonSchema(planLogResultSchema),
    description: '201 logged; 200 already logged',
  })
  async log(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
    @Res({ passthrough: true }) res: Response,
  ) {
    const [result, created] = await this.plan.log(userId, id, await this.locale.forUser(userId));
    res.status(created ? 201 : 200);
    return result;
  }

  @Post('shopping-list')
  @HttpCode(200)
  @ApiBody({ schema: jsonSchema(planShoppingSchema) })
  @ApiOkResponse({ schema: jsonSchema(shoppingListSchema) })
  async toShoppingList(
    @UserId() userId: string,
    @Body(new ZodPipe(planShoppingSchema)) body: PlanShoppingInput,
  ) {
    const items = await this.plan.toShoppingList(userId, body, await this.locale.forUser(userId));
    return { items };
  }
}
