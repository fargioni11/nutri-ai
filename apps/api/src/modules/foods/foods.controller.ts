import { Body, Controller, Get, Param, Post, Query } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiBody,
  ApiOkResponse,
  ApiQuery,
  ApiTags,
} from '@nestjs/swagger';
import { z } from 'zod';
import { LocaleService } from '../../common/locale';
import { jsonSchema, uuid, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import {
  createFoodSchema,
  foodDetailSchema,
  foodPageSchema,
  searchQuerySchema,
  type CreateFoodInput,
  type SearchQuery,
} from './foods.schemas';
import { FoodsService } from './foods.service';

@ApiTags('foods')
@ApiBearerAuth()
@Controller('v1/foods')
export class FoodsController {
  constructor(
    private readonly foods: FoodsService,
    private readonly locale: LocaleService,
  ) {}

  @Get()
  @ApiQuery({ name: 'q', required: false })
  @ApiQuery({ name: 'limit', required: false })
  @ApiQuery({ name: 'cursor', required: false })
  @ApiOkResponse({ schema: jsonSchema(foodPageSchema) })
  async search(
    @UserId() userId: string,
    @Query(new ZodPipe(searchQuerySchema)) query: SearchQuery,
  ) {
    return this.foods.search(userId, query, await this.locale.forUser(userId));
  }

  @Get('barcode/:code')
  @ApiOkResponse({ schema: jsonSchema(foodDetailSchema) })
  async byBarcode(
    @UserId() userId: string,
    @Param('code', new ZodPipe(z.string().regex(/^\d{8,14}$/))) code: string,
  ) {
    return this.foods.byBarcode(userId, code, await this.locale.forUser(userId));
  }

  @Get(':id')
  @ApiOkResponse({ schema: jsonSchema(foodDetailSchema) })
  async detail(@UserId() userId: string, @Param('id', new ZodPipe(uuid)) id: string) {
    return this.foods.detail(userId, id, await this.locale.forUser(userId));
  }

  @Post()
  @ApiBody({ schema: jsonSchema(createFoodSchema) })
  @ApiCreatedResponse({ schema: jsonSchema(foodDetailSchema) })
  async create(
    @UserId() userId: string,
    @Body(new ZodPipe(createFoodSchema)) body: CreateFoodInput,
  ) {
    return this.foods.createCustom(userId, body, await this.locale.forUser(userId));
  }
}
