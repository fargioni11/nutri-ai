import 'reflect-metadata';
import { Test } from '@nestjs/testing';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { execSync } from 'node:child_process';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/bootstrap';
import { ENV, loadEnv, type Env } from '../src/config/env';
import { PrismaService } from '../src/prisma/prisma.service';
import { OFF_FETCH } from '../src/modules/foods/foods.service';

export const TEST_DB =
  process.env.DATABASE_URL_TEST ?? 'postgresql://nutri:nutri_local_dev@localhost:5432/nutri_test';

let migrated = false;

export async function createTestApp(
  overrides: Partial<Record<keyof Env, string>> = {},
  offFetch?: typeof fetch,
) {
  if (!migrated) {
    execSync('npx prisma migrate deploy', {
      env: { ...process.env, DATABASE_URL: TEST_DB },
      stdio: 'pipe',
    });
    migrated = true;
  }
  const env = loadEnv({
    NODE_ENV: 'test',
    DATABASE_URL: TEST_DB,
    JWT_ACCESS_SECRET: 'test-secret-test-secret-test-secret-42',
    AUTH_PROVIDER: 'local',
    AI_PROVIDER: 'mock',
    RATE_LIMIT_PER_MIN: '10000',
    AUTH_RATE_LIMIT_PER_MIN: '10000',
    AI_RATE_LIMIT_PER_MIN: '10000',
    ...overrides,
  });
  let builder = Test.createTestingModule({ imports: [AppModule] })
    .overrideProvider(ENV)
    .useValue(env);
  if (offFetch) builder = builder.overrideProvider(OFF_FETCH).useValue(offFetch);
  const moduleRef = await builder.compile();
  const app = moduleRef.createNestApplication<NestExpressApplication>({ bodyParser: false });
  configureApp(app, env);
  await app.init();
  const prisma = app.get(PrismaService);
  return { app, prisma, env };
}

export async function resetDb(prisma: PrismaService): Promise<void> {
  await prisma.$executeRawUnsafe(
    'TRUNCATE "BillingEvent","Subscription","CoachMemory","CoachSettings","HabitCheckin","HabitSetting","PlanEntry","ShoppingRequest","ShoppingItem","RecipeIngredient","Recipe","AiAnalysis","DiaryEntry","HydrationEntry","WeightEntry","FoodPortion","Food","RefreshToken","Targets","Profile","User" CASCADE',
  );
}

export async function seedFoods(prisma: PrismaService) {
  const rice = await prisma.food.create({
    data: {
      name: 'Arroz blanco cocido',
      nameEn: 'White rice, cooked',
      searchText: 'arroz blanco cocido white rice cooked',
      state: 'cooked',
      sourceCode: 'SYNTHETIC_DEMO',
      energyKcal: 130,
      proteinG: 2.7,
      carbsG: 28,
      fatG: 0.3,
      fiberG: 0.4,
      sugarG: 0.1,
      saturatedFatG: 0.1,
      sodiumMg: 1,
      portions: { create: [{ label: 'Taza', labelEn: 'Cup', grams: 160, isDefault: true }] },
    },
    include: { portions: true },
  });
  const peanuts = await prisma.food.create({
    data: {
      name: 'Maní tostado',
      searchText: 'mani tostado',
      sourceCode: 'SYNTHETIC_DEMO',
      barcode: '2000000000015',
      energyKcal: 585,
      proteinG: 24,
      carbsG: 21,
      fatG: 50,
      fiberG: null,
      sodiumMg: null,
    },
    include: { portions: true },
  });
  return { rice, peanuts };
}

export const validRegister = (email: string) => ({
  email,
  password: 'correct-horse-battery',
  displayName: 'Tester',
  locale: 'es-AR',
  confirmedAdult: true,
  acceptedTermsVersion: '2026-12-draft',
});

export const validProfile = {
  birthDate: '1990-01-15',
  sex: 'female',
  heightCm: 165,
  weightKg: 65,
  activityLevel: 'light',
  goal: 'maintain',
  weeklyRateKg: 0,
  timezone: 'America/Argentina/Buenos_Aires',
};
