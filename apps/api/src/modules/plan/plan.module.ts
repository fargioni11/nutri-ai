import { Module } from '@nestjs/common';
import { DiaryModule } from '../diary/diary.module';
import { FoodsModule } from '../foods/foods.module';
import { ShoppingModule } from '../shopping/shopping.module';
import { PlanController } from './plan.controller';
import { PlanService } from './plan.service';

@Module({
  imports: [DiaryModule, FoodsModule, ShoppingModule],
  controllers: [PlanController],
  providers: [PlanService],
})
export class PlanModule {}
