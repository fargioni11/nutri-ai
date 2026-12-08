import { Module } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { WeightsController } from './weights.controller';

@Module({ controllers: [WeightsController], providers: [DateGuard] })
export class WeightsModule {}
