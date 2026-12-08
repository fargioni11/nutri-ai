import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/utils/dates.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/foods/data/food_providers.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/features/plan/data/plan_providers.dart';
import 'package:nutri_ai/features/plan/domain/plan.dart';
import 'package:nutri_ai/features/plan/domain/plan_repository.dart';
import 'package:nutri_ai/features/plan/presentation/plan_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

const recipeFood = FoodDetail(
  id: 'food-recipe',
  name: 'Arroz con maní',
  source: FoodSource(code: 'RECIPE', label: 'Tu receta', isSynthetic: false),
  nutrientsPer100g: Nutrients(energyKcal: 221),
  defaultPortion: Portion(id: 'p-recipe', label: 'Porción (1/2)', grams: 100),
  portions: [Portion(id: 'p-recipe', label: 'Porción (1/2)', grams: 100)],
);

/// In-memory plan backed by the food fixtures (52 kcal/100 g apple).
class FakePlanRepository implements PlanRepository {
  final entries = <PlanEntry>[];
  final saved = <(String, PlanEntryInput)>[];
  final deleted = <String>[];
  final logged = <String>[];
  final ranges = <String>[];
  final shoppingCalls = <(String, String, int)>[];
  Object? shoppingFailure;
  Object? saveFailure;

  PlanEntry build(String id, PlanEntryInput input, {String? diaryEntryId}) {
    final food = [
      appleFood,
      recipeFood,
    ].firstWhere((f) => f.id == input.foodId);
    final (grams, portion, quantity) = switch (input.amount) {
      PlanGrams(:final grams) => (grams, null, null),
      PlanPortion(:final portionId, :final quantity) => () {
        final p = food.portions.firstWhere((p) => p.id == portionId);
        return (p.grams * quantity, p, quantity);
      }(),
    };
    return PlanEntry(
      id: id,
      date: input.date,
      mealType: input.mealType,
      foodId: food.id,
      foodName: food.name,
      source: food.source,
      grams: grams,
      portion: portion,
      quantity: quantity,
      nutrients: Nutrients(
        energyKcal: food.nutrientsPer100g.energyKcal == null
            ? null
            : (food.nutrientsPer100g.energyKcal! * grams / 100).round(),
      ),
      diaryEntryId: diaryEntryId,
    );
  }

  @override
  Future<PlanRange> range(String from, {int days = PlanLimits.days}) async {
    ranges.add(from);
    return PlanRange(
      from: from,
      to: shiftApiDate(from, days - 1),
      targets: testTargets,
      days: [
        for (var i = 0; i < days; i++)
          () {
            final date = shiftApiDate(from, i);
            final dayEntries = entries.where((e) => e.date == date).toList();
            final unknown = dayEntries
                .where((e) => e.nutrients.energyKcal == null)
                .length;
            return PlanDay(
              date: date,
              totals: Nutrients(
                energyKcal: dayEntries.fold<num>(
                  0,
                  (s, e) => s + (e.nutrients.energyKcal ?? 0),
                ),
              ),
              unknown: unknown > 0 ? {NutrientKey.energyKcal: unknown} : {},
              entries: dayEntries,
            );
          }(),
      ],
    );
  }

  @override
  Future<PlanEntry> save(String id, PlanEntryInput input) async {
    saved.add((id, input));
    if (saveFailure != null) throw saveFailure!;
    final entry = build(id, input);
    entries
      ..removeWhere((e) => e.id == id)
      ..add(entry);
    return entry;
  }

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    entries.removeWhere((e) => e.id == id);
  }

  @override
  Future<DiaryEntry> log(String id) async {
    logged.add(id);
    final i = entries.indexWhere((e) => e.id == id);
    final e = entries[i];
    entries[i] = PlanEntry(
      id: e.id,
      date: e.date,
      mealType: e.mealType,
      foodId: e.foodId,
      foodName: e.foodName,
      source: e.source,
      grams: e.grams,
      portion: e.portion,
      quantity: e.quantity,
      nutrients: e.nutrients,
      diaryEntryId: 'd-$id',
    );
    return entryFixture(id: 'd-$id', date: e.date);
  }

  @override
  Future<int> toShoppingList(String requestId, String from, int days) async {
    shoppingCalls.add((requestId, from, days));
    if (shoppingFailure != null) throw shoppingFailure!;
    return 2;
  }
}

void main() {
  late FakePlanRepository plan;
  var ids = 0;

  setUp(() {
    ids = 0;
    plan = FakePlanRepository();
  });

  List<Override> overrides() => [
    planRepositoryProvider.overrideWithValue(plan),
    foodRepositoryProvider.overrideWithValue(
      FakeFoodRepository(foods: [appleFood, recipeFood]),
    ),
    planIdGeneratorProvider.overrideWithValue(() => 'id-${ids++}'),
  ];

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpScreen(tester, const PlanScreen(), overrides: overrides());
    await tester.pumpAndSettle();
  }

  PlanEntryInput input(
    String date, {
    MealType meal = MealType.dinner,
    PlanAmount amount = const PlanPortion(portionId: 'p-medium', quantity: 1),
    String foodId = 'food-apple',
  }) => PlanEntryInput(
    date: date,
    mealType: meal,
    foodId: foodId,
    amount: amount,
  );

  testWidgets('shows the week with entries grouped by meal and day kcal', (
    tester,
  ) async {
    plan.entries
      ..add(plan.build('a', input('2026-12-07', meal: MealType.breakfast)))
      ..add(
        plan.build(
          'b',
          input('2026-12-07', amount: const PlanGrams(100)),
          diaryEntryId: 'd1',
        ),
      );
    await pump(tester);
    expect(plan.ranges, ['2026-12-07']);
    expect(find.byKey(const Key('planWeekRange')), findsOneWidget);
    expect(find.text('7 dic – 13 dic'), findsOneWidget);
    expect(find.byKey(const Key('planDay_2026-12-13')), findsOneWidget);
    // 94 + 52 kcal.
    expect(find.text('146 de 2.000 kcal'), findsOneWidget);
    expect(find.text('Desayuno'), findsOneWidget);
    expect(find.text('Cena'), findsOneWidget);
    expect(find.text('1 × Mediana (180 g) · 94 kcal'), findsOneWidget);
    expect(find.text('100 g · 52 kcal'), findsOneWidget);
    expect(find.byKey(const Key('planLogged_b')), findsOneWidget);
    expect(find.byKey(const Key('planLogged_a')), findsNothing);
    expect(find.text('Nada planificado.'), findsNWidgets(6));
  });

  testWidgets('navigates between weeks', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('planNextWeek')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('planPreviousWeek')));
    await tester.tap(find.byKey(const Key('planPreviousWeek')));
    await tester.pumpAndSettle();
    expect(plan.ranges, ['2026-12-07', '2026-12-14', '2026-11-30']);
    await tester.tap(find.byTooltip('Ir a esta semana'));
    await tester.pumpAndSettle();
    expect(find.text('7 dic – 13 dic'), findsOneWidget);
  });

  testWidgets('adds a recipe portion via the picker and editor', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('planAdd_2026-12-09')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'arroz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arroz con maní'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('planEditorFood')), findsOneWidget);
    expect(find.text('× 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('planEditorQtyIncrease')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('planEditorSave')));
    await tester.pumpAndSettle();

    final (id, sent) = plan.saved.single;
    expect(id, 'id-0');
    expect(sent.date, '2026-12-09');
    expect(sent.mealType, MealType.lunch);
    expect(sent.foodId, 'food-recipe');
    final amount = sent.amount as PlanPortion;
    expect((amount.portionId, amount.quantity), ('p-recipe', 1.5));
    // Refreshed from the repository.
    expect(find.text('1,5 × Porción (1/2) (150 g) · 332 kcal'), findsOneWidget);
  });

  testWidgets('editor validates grams and keeps the id on retry', (
    tester,
  ) async {
    plan.entries.add(plan.build('a', input('2026-12-08')));
    plan.saveFailure = const AppFailure.network();
    await pump(tester);
    await tester.tap(find.byKey(const Key('planEntry_a')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gramos').first);
    await tester.pumpAndSettle();
    expect(find.text('180'), findsOneWidget); // prefilled from the portion
    await tester.enterText(find.byKey(const Key('planEditorGrams')), '0');
    await tester.tap(find.byKey(const Key('planEditorSave')));
    await tester.pumpAndSettle();
    expect(
      find.text('Ingresá una cantidad entre 0,01 y 5000 g.'),
      findsOneWidget,
    );
    expect(plan.saved, isEmpty);

    await tester.enterText(find.byKey(const Key('planEditorGrams')), '250,5');
    await tester.tap(find.byKey(const Key('planEditorSave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('planEditorError')), findsOneWidget);
    plan.saveFailure = null;
    await tester.tap(find.byKey(const Key('planEditorSave')));
    await tester.pumpAndSettle();
    expect(plan.saved.map((s) => s.$1), ['a', 'a']);
    expect((plan.saved.last.$2.amount as PlanGrams).grams, 250.5);
    expect(find.text('250,5 g · 130 kcal'), findsOneWidget);
  });

  testWidgets('logs today but not future items', (tester) async {
    plan.entries
      ..add(plan.build('today', input('2026-12-07')))
      ..add(plan.build('later', input('2026-12-08')));
    await pump(tester);
    await tester.tap(find.byKey(const Key('planMenu_later')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('planActionLog')), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('planMenu_today')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('planActionLog')));
    await tester.pumpAndSettle();
    expect(plan.logged, ['today']);
    expect(find.text('Lo registramos en tu diario.'), findsOneWidget);
    expect(find.byKey(const Key('planLogged_today')), findsOneWidget);
  });

  testWidgets('remove offers undo that restores the same item', (tester) async {
    plan.entries.add(plan.build('a', input('2026-12-08')));
    await pump(tester);
    await tester.tap(find.byKey(const Key('planMenu_a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('planActionRemove')));
    await tester.pumpAndSettle();
    expect(plan.deleted, ['a']);
    expect(find.byKey(const Key('planEntry_a')), findsNothing);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    final (id, restored) = plan.saved.single;
    expect(id, 'a');
    expect((restored.amount as PlanPortion).portionId, 'p-medium');
    expect(find.byKey(const Key('planEntry_a')), findsOneWidget);
  });

  testWidgets('generates the shopping list; retry reuses the request id', (
    tester,
  ) async {
    plan.shoppingFailure = const AppFailure(
      kind: FailureKind.validation,
      status: 422,
      code: 'PLAN_EMPTY',
    );
    await pump(tester);
    Future<void> generate() async {
      await tester.tap(find.byKey(const Key('planToShopping')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planToShoppingConfirm')));
      await tester.pumpAndSettle();
    }

    await generate();
    expect(
      find.text('No hay nada planificado sin registrar en esta semana.'),
      findsOneWidget,
    );
    plan.shoppingFailure = null;
    await generate();
    expect(plan.shoppingCalls, [
      ('id-0', '2026-12-07', 7),
      ('id-0', '2026-12-07', 7),
    ]);
    expect(
      find.text('Agregamos lo planificado a tu lista de compras.'),
      findsOneWidget,
    );
    await generate();
    expect(plan.shoppingCalls.last.$1, 'id-1');
  });

  testWidgets('flags days with unknown calories', (tester) async {
    plan.entries.add(
      PlanEntry(
        id: 'x',
        date: '2026-12-10',
        mealType: MealType.snack,
        foodId: 'food-apple',
        foodName: 'Sin datos',
        source: demoSource,
        grams: 50,
        nutrients: const Nutrients(),
      ),
    );
    await pump(tester);
    expect(
      find.byKey(const Key('planDayIncomplete_2026-12-10')),
      findsOneWidget,
    );
    expect(find.text('50 g · — kcal'), findsOneWidget);
  });
}
