import { Module } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { HabitsController } from './habits.controller';
import { HabitsService } from './habits.service';

@Module({
  controllers: [HabitsController],
  providers: [HabitsService, DateGuard],
  exports: [HabitsService],
})
export class HabitsModule {}
