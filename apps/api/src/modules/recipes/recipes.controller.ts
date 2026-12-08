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
  recipeDetailSchema,
  recipeInputSchema,
  recipeListSchema,
  type RecipeInput,
} from './recipes.schemas';
import { RecipesService } from './recipes.service';

@ApiTags('recipes')
@ApiBearerAuth()
@Controller('v1/recipes')
export class RecipesController {
  constructor(
    private readonly recipes: RecipesService,
    private readonly locale: LocaleService,
  ) {}

  @Get()
  @ApiOkResponse({ schema: jsonSchema(recipeListSchema) })
  async list(@UserId() userId: string) {
    return { items: await this.recipes.list(userId) };
  }

  @Get(':id')
  @ApiOkResponse({ schema: jsonSchema(recipeDetailSchema) })
  async detail(@UserId() userId: string, @Param('id', new ZodPipe(uuid)) id: string) {
    return this.recipes.detail(userId, id, await this.locale.forUser(userId));
  }

  @Post()
  @ApiBody({ schema: jsonSchema(recipeInputSchema) })
  @ApiCreatedResponse({ schema: jsonSchema(recipeDetailSchema) })
  async create(@UserId() userId: string, @Body(new ZodPipe(recipeInputSchema)) body: RecipeInput) {
    return this.recipes.create(userId, body, await this.locale.forUser(userId));
  }

  @Put(':id')
  @ApiBody({ schema: jsonSchema(recipeInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(recipeDetailSchema) })
  async update(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
    @Body(new ZodPipe(recipeInputSchema)) body: RecipeInput,
  ) {
    return this.recipes.update(userId, id, body, await this.locale.forUser(userId));
  }

  @Delete(':id')
  @HttpCode(204)
  @ApiNoContentResponse()
  async remove(@UserId() userId: string, @Param('id', new ZodPipe(uuid)) id: string) {
    await this.recipes.remove(userId, id);
  }
}
