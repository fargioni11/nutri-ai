// Live contract test: real client repositories against a running API.
// Skipped unless LIVE_API_BASE_URL is set, e.g.:
//   LIVE_API_BASE_URL=http://localhost:3000 flutter test test/live
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/db/app_database.dart';
import 'package:nutri_ai/core/db/day_cache_store.dart';
import 'package:nutri_ai/core/db/document_cache_store.dart';
import 'package:nutri_ai/core/db/outbox_store.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/core/utils/dates.dart';
import 'package:nutri_ai/features/ai/data/remote_ai_repository.dart';
import 'package:nutri_ai/features/auth/data/remote_auth_repository.dart';
import 'package:nutri_ai/features/auth/domain/user.dart';
import 'package:nutri_ai/features/diary/data/remote_diary_repository.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/foods/data/remote_food_repository.dart';
import 'package:nutri_ai/features/onboarding/data/remote_profile_repository.dart';
import 'package:nutri_ai/features/recipes/data/remote_recipe_repository.dart';
import 'package:nutri_ai/features/recipes/domain/recipe.dart';
import 'package:nutri_ai/features/onboarding/domain/profile_models.dart';
import 'package:nutri_ai/features/coach/data/remote_coach_repository.dart';
import 'package:nutri_ai/features/coach/domain/coach.dart';
import 'package:nutri_ai/features/habits/data/remote_habits_repository.dart';
import 'package:nutri_ai/features/settings/data/data_export.dart';
import 'package:nutri_ai/features/subscription/data/subscription_providers.dart';
import 'package:nutri_ai/features/weight/data/remote_weight_repository.dart';
import 'package:nutri_ai/features/weight/domain/weight.dart';
import 'package:nutri_ai/features/habits/domain/habits.dart';
import 'package:nutri_ai/features/plan/data/remote_plan_repository.dart';
import 'package:nutri_ai/features/plan/domain/plan.dart';
import 'package:nutri_ai/features/shopping/data/local_first_shopping_repository.dart';
import 'package:nutri_ai/features/shopping/domain/shopping_item.dart';
import 'package:uuid/uuid.dart';

void main() {
  final baseUrl = Platform.environment['LIVE_API_BASE_URL'];

  test('register → onboarding → search → barcode (hit + 404) → add (portion) → recipe (create/log/delete) → shopping list (offline-first + from recipe) → weekly plan (plan/log/shopping) → habits → coach (reply/safety/memory) → AI text+photo → weight from Health → plan status → data export → add (ai_text) → day summary → water → delete account', () async {
    final storage = InMemoryTokenStorage();
    final expired = StreamController<void>.broadcast();
    final api = ApiClient(
      createAuthenticatedDio(
        baseUrl: baseUrl!,
        storage: storage,
        onSessionExpired: () => expired.add(null),
      ),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final auth = RemoteAuthRepository(
      api: api,
      storage: storage,
      sessionExpired: expired.stream,
    );
    final email = 'live-${DateTime.now().microsecondsSinceEpoch}@example.com';

    final user = await auth.register(
      RegisterInput(
        email: email,
        password: 'live-contract-pass',
        locale: 'es-AR',
        confirmedAdult: true,
        acceptedTermsVersion: '2026-12-draft',
      ),
    );
    expect(user.onboardingCompleted, isFalse);

    final profile = await RemoteProfileRepository(api).saveProfile(
      const ProfileInput(
        birthDate: '1990-03-01',
        sex: Sex.female,
        heightCm: 165,
        weightKg: 65,
        activityLevel: ActivityLevel.light,
        goal: Goal.maintain,
        weeklyRateKg: 0,
        timezone: 'America/Argentina/Buenos_Aires',
      ),
    );
    expect(profile.targets!.energyKcal, greaterThan(1200));

    final foods = RemoteFoodRepository(api);
    final page = await foods.search('arroz cocido');
    expect(page.items, isNotEmpty);
    final detail = await foods.getFood(page.items.first.id);
    expect(detail.portions, isNotEmpty);

    // Barcode: synthetic seed EAN-13 is found; an unknown valid code is 404.
    final scanned = await foods.getByBarcode('2000000000015');
    expect(scanned.barcode, '2000000000015');
    await expectLater(
      foods.getByBarcode('7790001234568'),
      throwsA(
        isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.notFound),
      ),
    );

    final diary = RemoteDiaryRepository(
      api: api,
      cache: DayCacheStore(db),
      outbox: OutboxStore(db),
    );
    // "Today" is the profile's day (Buenos Aires, fixed UTC-3, no DST), not the
    // machine's: they differ between 00:00 and 03:00 UTC.
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 3));
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final written = await diary.addEntry(
      NewDiaryEntry(
        clientId: const Uuid().v4(),
        date: today,
        mealType: MealType.lunch,
        foodId: detail.id,
        amount: PortionAmount(portionId: detail.portions.first.id, quantity: 1),
      ),
    );
    expect(written, isA<WriteDone<DiaryEntry>>());
    await diary.addWater(
      clientId: const Uuid().v4(),
      date: today,
      amountMl: 250,
    );

    // Recipe: backend computes it; logged as its derived food (origin recipe).
    final recipes = RemoteRecipeRepository(api);
    final recipe = await recipes.create(
      RecipeInput(
        name: 'Receta en vivo',
        servings: 2,
        ingredients: [RecipeIngredientInput(foodId: detail.id, grams: 200)],
      ),
    );
    expect(recipe.rawWeightG, 200);
    expect(recipe.portion.grams, 100);
    expect(
      recipe.nutrientsPerPortion.energyKcal,
      closeTo((detail.nutrientsPer100g.energyKcal ?? 0), 1),
    );
    final recipeEntry = await diary.addEntry(
      NewDiaryEntry(
        clientId: const Uuid().v4(),
        date: today,
        mealType: MealType.dinner,
        foodId: recipe.foodId,
        amount: PortionAmount(portionId: recipe.portion.id, quantity: 1),
        origin: EntryOrigin.recipe,
      ),
    );
    expect(
      (recipeEntry as WriteDone<DiaryEntry>).value.origin,
      EntryOrigin.recipe,
    );
    expect((await recipes.list()).map((r) => r.id), contains(recipe.id));

    // Shopping list: local-first writes replayed to the real API.
    final shopping = LocalFirstShoppingRepository(
      db: db,
      cache: DocumentCacheStore(db),
      outbox: OutboxStore(db),
      api: api,
    );
    expect((await shopping.sync()).status, ShoppingSyncStatus.synced);
    final shopAt = DateTime.now().toUtc();
    final manual = ShoppingItem(
      id: const Uuid().v4(),
      label: 'Yerba',
      createdAt: shopAt,
      updatedAt: shopAt,
    );
    await shopping.save(manual);
    expect((await shopping.push()).status, ShoppingSyncStatus.synced);
    final fromRecipe = await shopping.addFromRecipes(const Uuid().v4(), [
      RecipeSelection(recipeId: recipe.id, servings: 4),
    ]);
    // 200 g for 2 servings ⇒ 400 g for 4, computed by the backend.
    expect(fromRecipe.firstWhere((i) => i.foodId == detail.id).grams, 400);
    await shopping.save(manual.copyWith(checked: true, updatedAt: shopAt));
    await shopping.delete([manual.id]);
    expect((await shopping.sync()).status, ShoppingSyncStatus.synced);
    final synced = (await shopping.watch().first)!;
    expect(synced.map((i) => i.id), isNot(contains(manual.id)));
    expect(synced, hasLength(1));

    // Weekly plan: plan the recipe today, log it once, buy the rest.
    final plan = RemotePlanRepository(api);
    final planDate = toApiDate(now);
    final planId = const Uuid().v4();
    final planned = await plan.save(
      planId,
      PlanEntryInput(
        date: planDate,
        mealType: MealType.dinner,
        foodId: recipe.foodId,
        amount: PlanPortion(portionId: recipe.portion.id, quantity: 2),
      ),
    );
    expect(planned.grams, 200);
    final week = await plan.range(toApiDate(startOfWeek(now)));
    expect(
      week.days.expand((d) => d.entries).map((e) => e.id),
      contains(planId),
    );
    final loggedPlan = await plan.log(planId);
    expect(loggedPlan.origin, EntryOrigin.plan);
    expect((await plan.log(planId)).id, loggedPlan.id); // idempotent
    final futureId = const Uuid().v4();
    await plan.save(
      futureId,
      PlanEntryInput(
        date: toApiDate(now.add(const Duration(days: 2))),
        mealType: MealType.lunch,
        foodId: detail.id,
        amount: const PlanGrams(150),
      ),
    );
    expect(
      await plan.toShoppingList(const Uuid().v4(), planDate, PlanLimits.days),
      greaterThanOrEqualTo(1),
    );
    await plan.delete(planId);
    await plan.delete(futureId);

    // Habits: weekly flexible goals; log_day derived from today's diary.
    final habits = RemoteHabitsRepository(api);
    final habitFrom = toApiDate(startOfWeek(now));
    await habits.configure(HabitKind.vegetables, active: true, targetDays: 1);
    await habits.setCheckin(HabitKind.vegetables, planDate, done: true);
    await habits.setCheckin(HabitKind.vegetables, planDate, done: true);
    final habitWeek = await habits.week(habitFrom);
    expect(habitWeek.today, planDate);
    final veg = habitWeek.habits.firstWhere(
      (h) => h.kind == HabitKind.vegetables,
    );
    expect((veg.active, veg.doneCount, veg.reached), (true, 1, true));
    final logDay = habitWeek.habits.firstWhere(
      (h) => h.kind == HabitKind.logDay,
    );
    expect(
      logDay.days.firstWhere((d) => d.date == planDate).status,
      HabitDayStatus.done,
    );

    await recipes.delete(recipe.id);
    expect(await recipes.list(), isEmpty);

    // AI (mock provider): suggestions only; the user confirms in grams.
    final ai = RemoteAiRepository(api);
    final analysis = await ai.analyzeText('arroz con pollo');
    expect(analysis.isSimulated, isTrue);
    expect(analysis.candidates, isNotEmpty);
    final candidate = analysis.candidates.firstWhere(
      (c) => c.matches.isNotEmpty,
    );
    final aiWritten = await diary.addEntry(
      NewDiaryEntry(
        clientId: const Uuid().v4(),
        date: today,
        mealType: MealType.lunch,
        foodId: candidate.matches.first.id,
        amount: GramsAmount(candidate.portionGrams.suggested),
        origin: EntryOrigin.aiText,
      ),
    );
    expect(
      (aiWritten as WriteDone<DiaryEntry>).value.origin,
      EntryOrigin.aiText,
    );
    // Smallest valid JPEG header is enough for the mock (magic bytes check).
    final photo = await ai.analyzeImage(
      Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 16, 0x4a, 0x46]),
      filename: 'plate.jpg',
    );
    expect(photo.isSimulated, isTrue);
    expect(photo.candidates, isNotEmpty);

    // Coach (mock provider): simulated reply, fixed referral, opt-in memory.
    final coach = RemoteCoachRepository(api);
    final reply = await coach.send('Dame ideas de desayuno', locale: 'es-AR');
    expect((reply.isSafety, reply.isSimulated), (false, true));
    expect(reply.reply, isNotEmpty);
    expect(reply.remainingToday, isNotNull);
    final safety = await coach.send('Estoy embarazada, ¿qué como?');
    expect(safety.isSafety, isTrue);
    expect(safety.category, SafetyCategory.pregnancy);
    expect(safety.remainingToday, isNull);
    final enabled = await coach.setMemoryEnabled(true);
    expect(enabled.memoryEnabled, isTrue);
    final note = await coach.addMemory('Prefiero desayunos salados');
    await expectLater(
      coach.addMemory('Tengo diabetes tipo 2'),
      throwsA(
        isA<AppFailure>().having((f) => f.code, 'code', 'MEMORY_SENSITIVE'),
      ),
    );
    expect((await coach.settings()).memory.single.id, note.id);
    final disabled = await coach.setMemoryEnabled(false);
    expect(disabled.memoryEnabled, isFalse);
    expect(disabled.memory, isEmpty);

    final day = await diary.getDay(today);
    expect(day.fromCache, isFalse);
    expect(day.summary.totals.energyKcal, greaterThan(0));
    expect(day.summary.water.totalMl, 250);

    // Weight imported from Health keeps its source (ADR-0016).
    final weightsRepo = RemoteWeightRepository(api);
    final imported = await weightsRepo.upsert(
      date: today,
      weightKg: 64.85,
      source: WeightSource.health,
    );
    expect((imported.weightKg, imported.source), (64.85, WeightSource.health));

    // Plan state comes from the backend; no purchase without RevenueCat.
    final billing = await SubscriptionRepository(api).status();
    expect(billing.premiumActive, isFalse);
    expect(billing.aiDaily, greaterThan(0));

    // Data export: real download with every section, no secrets.
    final export = await DataExportRepository(api).download();
    expect(export.filename, startsWith('nutri-ai-export-'));
    final exported =
        jsonDecode(utf8.decode(export.bytes)) as Map<String, dynamic>;
    expect(exported['formatVersion'], 1);
    expect(exported['diary'], isNotEmpty);
    expect((exported['weights'] as List).last, {
      'date': today,
      'weightKg': 64.85,
      'source': 'health',
    });
    expect(utf8.decode(export.bytes), isNot(contains('passwordHash')));

    await auth.deleteAccount();
    await expired.close();
  }, skip: baseUrl == null ? 'Set LIVE_API_BASE_URL to run' : false);
}
