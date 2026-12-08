import { Module } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { FoodsModule } from '../foods/foods.module';
import { DiaryController } from './diary.controller';
import { DiaryService } from './diary.service';

@Module({
  imports: [FoodsModule],
  controllers: [DiaryController],
  providers: [DiaryService, DateGuard],
  exports: [DiaryService, DateGuard],
})
export class DiaryModule {}
