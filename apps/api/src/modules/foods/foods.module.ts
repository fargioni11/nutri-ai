import { Module } from '@nestjs/common';
import { LocaleService } from '../../common/locale';
import { FoodsController } from './foods.controller';
import { FoodsService, OFF_FETCH } from './foods.service';

@Module({
  controllers: [FoodsController],
  providers: [FoodsService, LocaleService, { provide: OFF_FETCH, useValue: fetch }],
  exports: [FoodsService, LocaleService],
})
export class FoodsModule {}
