import { Module } from '@nestjs/common';
import { DateGuard } from '../../common/date-guard';
import { ProgressController } from './progress.controller';

@Module({ controllers: [ProgressController], providers: [DateGuard] })
export class ProgressModule {}
