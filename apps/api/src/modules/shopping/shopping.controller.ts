import { Body, Controller, Delete, Get, HttpCode, Param, Post, Put } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiBody,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiTags,
} from '@nestjs/swagger';
import { LocaleService } from '../../common/locale';
import { jsonSchema, uuid, ZodPipe } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import {
  fromRecipesSchema,
  shoppingItemInputSchema,
  shoppingItemSchema,
  shoppingListSchema,
  type FromRecipesInput,
  type ShoppingItemInput,
} from './shopping.schemas';
import { ShoppingService } from './shopping.service';

@ApiTags('shopping')
@ApiBearerAuth()
@Controller('v1/shopping-list')
export class ShoppingController {
  constructor(
    private readonly shopping: ShoppingService,
    private readonly locale: LocaleService,
  ) {}

  @Get()
  @ApiOkResponse({ schema: jsonSchema(shoppingListSchema) })
  async list(@UserId() userId: string) {
    return { items: await this.shopping.list(userId) };
  }

  @Put('items/:id')
  @ApiBody({ schema: jsonSchema(shoppingItemInputSchema) })
  @ApiOkResponse({ schema: jsonSchema(shoppingItemSchema) })
  upsert(
    @UserId() userId: string,
    @Param('id', new ZodPipe(uuid)) id: string,
    @Body(new ZodPipe(shoppingItemInputSchema)) body: ShoppingItemInput,
  ) {
    return this.shopping.upsert(userId, id, body);
  }

  @Delete('items/:id')
  @HttpCode(204)
  @ApiNoContentResponse()
  async remove(@UserId() userId: string, @Param('id', new ZodPipe(uuid)) id: string) {
    await this.shopping.remove(userId, id);
  }

  @Post('from-recipes')
  @HttpCode(200)
  @ApiBody({ schema: jsonSchema(fromRecipesSchema) })
  @ApiOkResponse({ schema: jsonSchema(shoppingListSchema) })
  async fromRecipes(
    @UserId() userId: string,
    @Body(new ZodPipe(fromRecipesSchema)) body: FromRecipesInput,
  ) {
    const items = await this.shopping.addFromRecipes(
      userId,
      body,
      await this.locale.forUser(userId),
    );
    return { items };
  }
}
