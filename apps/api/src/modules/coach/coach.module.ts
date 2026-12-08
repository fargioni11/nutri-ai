import { Module } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { ENV } from '../../config/env';
import { createAiProvider } from '../ai/ai.module';
import { AI_PROVIDER } from '../ai/providers/ai-provider';
import { FoodsModule } from '../foods/foods.module';
import { BillingModule } from '../billing/billing.module';
import { HabitsModule } from '../habits/habits.module';
import { CoachContextLoader } from './coach-context';
import { CoachController } from './coach.controller';
import { CoachService } from './coach.service';

@Module({
  // FoodsModule provides LocaleService.
  imports: [HabitsModule, FoodsModule, BillingModule],
  controllers: [CoachController],
  providers: [
    CoachService,
    CoachContextLoader,
    DateGuard,
    { provide: AI_PROVIDER, inject: [ENV], useFactory: createAiProvider },
  ],
})
export class CoachModule {}
