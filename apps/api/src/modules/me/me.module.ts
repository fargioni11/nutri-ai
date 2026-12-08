import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { DataExportService } from './data-export';
import { MeController } from './me.controller';
import { MeService } from './me.service';

@Module({
  imports: [AuthModule],
  controllers: [MeController],
  providers: [MeService, DataExportService],
  exports: [MeService],
})
export class MeModule {}
