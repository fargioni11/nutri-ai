import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { ConfigModule } from './config/config.module';
import { ENV, type Env } from './config/env';
import { PrismaModule } from './prisma/prisma.module';
import { AiModule } from './modules/ai/ai.module';
import { CoachModule } from './modules/coach/coach.module';
import { AuthModule } from './modules/auth/auth.module';
import { DiaryModule } from './modules/diary/diary.module';
import { FoodsModule } from './modules/foods/foods.module';
import { HealthModule } from './modules/health/health.module';
import { HydrationModule } from './modules/hydration/hydration.module';
import { MeModule } from './modules/me/me.module';
import { HabitsModule } from './modules/habits/habits.module';
import { PlanModule } from './modules/plan/plan.module';
import { ShoppingModule } from './modules/shopping/shopping.module';
import { RecipesModule } from './modules/recipes/recipes.module';
import { ProgressModule } from './modules/progress/progress.module';
import { WeightsModule } from './modules/weights/weights.module';
import { BillingModule } from './modules/billing/billing.module';

@Module({
  imports: [
    ConfigModule,
    PrismaModule,
    ThrottlerModule.forRootAsync({
      inject: [ENV],
      useFactory: (env: Env) => [
        { name: 'default', ttl: 60_000, limit: env.RATE_LIMIT_PER_MIN },
        // Stricter bucket only for credential endpoints (brute-force protection).
        {
          name: 'auth',
          ttl: 60_000,
          limit: env.AUTH_RATE_LIMIT_PER_MIN,
          skipIf: (ctx) => ctx.getClass().name !== 'AuthController',
        },
        // Paid AI calls and in-memory uploads: runs before the upload interceptor buffers files.
        {
          name: 'ai',
          ttl: 60_000,
          limit: env.AI_RATE_LIMIT_PER_MIN,
          skipIf: (ctx) =>
            !(
              ctx.getClass().name === 'AiController' ||
              (ctx.getClass().name === 'CoachController' && ctx.getHandler().name === 'message')
            ),
        },
      ],
    }),
    HealthModule,
    AuthModule,
    MeModule,
    FoodsModule,
    RecipesModule,
    ShoppingModule,
    PlanModule,
    HabitsModule,
    DiaryModule,
    HydrationModule,
    WeightsModule,
    ProgressModule,
    AiModule,
    CoachModule,
    BillingModule,
  ],
  providers: [{ provide: APP_GUARD, useClass: ThrottlerGuard }],
})
export class AppModule {}
