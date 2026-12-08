import { Module } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { HydrationController } from './hydration.controller';

@Module({ controllers: [HydrationController], providers: [DateGuard] })
export class HydrationModule {}
