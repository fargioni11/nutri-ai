import 'dart:async';

import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/features/auth/domain/auth_repository.dart';
import 'package:nutri_ai/features/auth/domain/user.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/diary/domain/diary_repository.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/features/foods/domain/food_repository.dart';
import 'package:nutri_ai/features/onboarding/domain/profile_models.dart';
import 'package:nutri_ai/features/onboarding/domain/profile_repository.dart';
import 'package:nutri_ai/features/reminders/data/notification_gateway.dart';
import 'package:nutri_ai/features/weight/domain/weight.dart';

import 'fixtures.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user});

  User? user;
  RegisterInput? lastRegister;
  final loginCalls = <(String, String)>[];
  AppFailure? loginFailure;
  final _expired = StreamController<void>.broadcast();

  @override
  Stream<void> get sessionExpired => _expired.stream;

  void expireSession() => _expired.add(null);

  @override
  Future<User?> restoreSession() async => user;

  @override
  Future<User> login({required String email, required String password}) async {
    loginCalls.add((email, password));
    if (loginFailure != null) throw loginFailure!;
    return user = testUser;
  }

  @override
  Future<User> register(RegisterInput input) async {
    lastRegister = input;
    return user = User(
      id: 'u-new',
      email: input.email,
      displayName: input.displayName,
      locale: input.locale,
      onboardingCompleted: false,
    );
  }

  @override
  Future<void> logout() async => user = null;

  @override
  Future<User> refreshCurrentUser() async {
    final u = user;
    if (u == null) throw const AppFailure(kind: FailureKind.unauthorized);
    return u;
  }

  /// Simulates the backend marking onboarding as completed.
  void markOnboarded() => user = user?.copyWith(onboardingCompleted: true);

  @override
  Future<void> deleteAccount() async => user = null;
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.warnings = const ['CONSULT_PROFESSIONAL']});

  final List<String> warnings;
  ProfileInput? lastInput;
  void Function()? onSaved;

  @override
  Future<ProfileResult> saveProfile(ProfileInput input) async {
    lastInput = input;
    onSaved?.call();
    return ProfileResult(
      profile: null,
      targets: testTargets,
      warnings: warnings,
    );
  }
}

class FakeTimezoneProvider implements TimezoneProvider {
  const FakeTimezoneProvider([this.tz = 'America/Argentina/Buenos_Aires']);

  final String tz;

  @override
  Future<String> currentTimezone() async => tz;
}

class FakeFoodRepository implements FoodRepository {
  FakeFoodRepository({List<FoodDetail>? foods}) : foods = foods ?? [appleFood];

  final List<FoodDetail> foods;
  final queries = <String>[];
  CreateFoodInput? lastCreated;
  final barcodeLookups = <String>[];

  /// When set, barcode lookups throw this (e.g. a network failure).
  Object? barcodeFailure;

  @override
  Future<FoodPage> search(
    String query, {
    String? cursor,
    int limit = 20,
  }) async {
    queries.add(query);
    final q = query.toLowerCase();
    return FoodPage(
      items: foods.where((f) => f.name.toLowerCase().contains(q)).toList(),
    );
  }

  @override
  Future<FoodDetail> getFood(String id) async => foods.firstWhere(
    (f) => f.id == id,
    orElse: () => throw const AppFailure(kind: FailureKind.notFound),
  );

  @override
  Future<FoodDetail> getByBarcode(String code) async {
    barcodeLookups.add(code);
    if (barcodeFailure != null) throw barcodeFailure!;
    return foods.firstWhere(
      (f) => f.barcode == code,
      orElse: () => throw const AppFailure(
        kind: FailureKind.notFound,
        status: 404,
        code: 'FOOD_NOT_FOUND',
      ),
    );
  }

  @override
  Future<FoodDetail> createFood(CreateFoodInput input) async {
    lastCreated = input;
    final food = FoodDetail(
      id: 'food-custom-${foods.length}',
      name: input.name,
      brand: input.brand,
      source: const FoodSource(
        code: 'USER',
        label: 'Propio',
        isSynthetic: false,
      ),
      energyKcalPer100g: input.nutrientsPer100g.energyKcal,
      nutrientsPer100g: input.nutrientsPer100g,
    );
    foods.add(food);
    return food;
  }
}

/// In-memory diary. Acts as a stand-in backend: it computes entry nutrients
/// from per-100 g values so the UI has something realistic to render.
class FakeDiaryRepository implements DiaryRepository {
  FakeDiaryRepository({
    this.foods = const [appleFood],
    Map<String, DaySummary>? days,
  }) : _fixedDays = days ?? {};

  final List<FoodDetail> foods;
  final Map<String, DaySummary> _fixedDays;
  final entries = <DiaryEntry>[];
  final added = <NewDiaryEntry>[];
  final waters = <String, int>{};
  bool fromCache = false;
  Object? dayError;

  @override
  Future<DayResult> getDay(String date) async {
    if (dayError != null) throw dayError!;
    final fixed = _fixedDays[date];
    if (fixed != null) return DayResult(summary: fixed, fromCache: fromCache);
    final dayEntries = entries.where((e) => e.date == date).toList();
    num? sum(Iterable<DiaryEntry> list, NutrientKey key) {
      final known = list.map((e) => e.nutrients[key]).whereType<num>();
      return known.isEmpty ? null : known.fold<num>(0, (a, b) => a + b);
    }

    Nutrients totals(Iterable<DiaryEntry> list) => Nutrients(
      energyKcal: sum(list, NutrientKey.energyKcal),
      proteinG: sum(list, NutrientKey.proteinG),
      carbsG: sum(list, NutrientKey.carbsG),
      fatG: sum(list, NutrientKey.fatG),
      fiberG: sum(list, NutrientKey.fiberG),
    );
    return DayResult(
      fromCache: fromCache,
      summary: DaySummary(
        date: date,
        targets: testTargets,
        totals: totals(dayEntries),
        meals: [
          for (final type in MealType.values)
            MealSummary(
              mealType: type,
              totals: totals(dayEntries.where((e) => e.mealType == type)),
              entries: dayEntries.where((e) => e.mealType == type).toList(),
            ),
        ],
        water: WaterSummary(totalMl: waters[date] ?? 0, targetMl: 2000),
      ),
    );
  }

  @override
  Future<WriteResult<DiaryEntry>> addEntry(NewDiaryEntry entry) async {
    added.add(entry);
    final food = foods.firstWhere((f) => f.id == entry.foodId);
    final amount = entry.amount;
    Portion? portion;
    num? quantity;
    final num grams;
    switch (amount) {
      case PortionAmount(:final portionId, quantity: final q):
        portion = food.portions.firstWhere((p) => p.id == portionId);
        quantity = q;
        grams = portion.grams * q;
      case GramsAmount(grams: final g):
        grams = g;
    }
    num? scale(num? per100) => per100 == null ? null : per100 * grams / 100;
    final n = food.nutrientsPer100g;
    final created = DiaryEntry(
      id: 'e-${entries.length + 1}',
      clientId: entry.clientId,
      date: entry.date,
      mealType: entry.mealType,
      origin: entry.origin,
      food: EntryFood(id: food.id, name: food.name, source: food.source),
      grams: grams,
      portion: portion,
      quantity: quantity,
      nutrients: Nutrients(
        energyKcal: scale(n.energyKcal),
        proteinG: scale(n.proteinG),
        carbsG: scale(n.carbsG),
        fatG: scale(n.fatG),
        fiberG: scale(n.fiberG),
      ),
      createdAt: DateTime.now().toUtc(),
    );
    entries.add(created);
    return WriteDone(created);
  }

  @override
  Future<DiaryEntry> updateEntry(String id, DiaryEntryPatch patch) async =>
      entries.firstWhere((e) => e.id == id);

  @override
  Future<void> deleteEntry(String id) async =>
      entries.removeWhere((e) => e.id == id);

  @override
  Future<WriteResult<WaterEntry>> addWater({
    required String clientId,
    required String date,
    required int amountMl,
  }) async {
    waters[date] = (waters[date] ?? 0) + amountMl;
    return WriteDone(
      WaterEntry(
        id: 'w-$clientId',
        clientId: clientId,
        amountMl: amountMl,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<Set<String>> syncPending() async => {};

  @override
  Stream<int> watchPendingCount() => Stream.value(0);
}

class FakeWeightRepository implements WeightRepository {
  final items = <WeightEntry>[];

  /// Dates whose upsert fails (partial import tests).
  final failDates = <String>{};

  @override
  Future<List<WeightEntry>> list({
    required String from,
    required String to,
  }) async => items
      .where((e) => e.date.compareTo(from) >= 0 && e.date.compareTo(to) <= 0)
      .toList();

  @override
  Future<WeightEntry> upsert({
    required String date,
    required num weightKg,
    WeightSource source = WeightSource.manual,
  }) async {
    if (failDates.contains(date)) {
      throw const AppFailure(kind: FailureKind.validation, status: 422);
    }
    items.removeWhere((e) => e.date == date);
    final entry = WeightEntry(
      id: 'w-$date',
      date: date,
      weightKg: weightKg,
      source: source,
    );
    items.add(entry);
    return entry;
  }
}

/// Records what would be scheduled on the device.
class FakeNotificationGateway implements NotificationGateway {
  FakeNotificationGateway({this.grant = true, this.launch});

  bool grant;
  bool? granted;
  final String? launch;
  void Function(String? payload)? onTap;
  List<ScheduledNotification> scheduled = const [];
  String? channelName;
  int permissionRequests = 0;
  int replaceCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
  }) async => this.onTap = onTap;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    granted = grant;
    return grant;
  }

  @override
  Future<bool?> permissionGranted() async => granted;

  @override
  Future<void> replaceAll(
    List<ScheduledNotification> notifications, {
    required String channelName,
  }) async {
    replaceCalls++;
    this.channelName = channelName;
    scheduled = List.of(notifications);
  }

  @override
  Future<void> cancelAll() async => scheduled = const [];

  @override
  Future<void> openSettings() async => openSettingsCalls++;
}
