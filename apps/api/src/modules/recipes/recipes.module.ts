import { Module } from '@nestjs/common';
import { FoodsModule } from '../foods/foods.module';
import { RecipesController } from './recipes.controller';
import { RecipesService } from './recipes.service';

@Module({
  imports: [FoodsModule],
  controllers: [RecipesController],
  providers: [RecipesService],
})
export class RecipesModule {}
