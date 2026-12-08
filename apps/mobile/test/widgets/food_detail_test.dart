import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/diary/presentation/diary_providers.dart';
import 'package:nutri_ai/features/foods/data/food_providers.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/features/foods/presentation/food_detail_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  late FakeDiaryRepository diary;

  setUp(() => diary = FakeDiaryRepository());

  Future<void> pumpDetail(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpScreen(
      tester,
      const FoodDetailScreen(
        foodId: 'food-apple',
        meal: MealType.lunch,
        date: '2026-12-07',
      ),
      overrides: [
        foodRepositoryProvider.overrideWithValue(FakeFoodRepository()),
        diaryRepositoryProvider.overrideWithValue(diary),
        clientIdGeneratorProvider.overrideWithValue(() => 'client-uuid-1'),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows per-100 g nutrients, source and demo badge', (
    tester,
  ) async {
    await pumpDetail(tester);
    expect(find.text('Manzana'), findsWidgets);
    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Fuente: Datos demo'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('nutrient_energyKcal'))).data,
      '52 kcal',
    );
    // Unknown saturated fat is not rendered as 0.
    expect(
      tester.widget<Text>(find.byKey(const Key('nutrient_saturatedFatG'))).data,
      '—',
    );
  });

  testWidgets('add with portion + quantity calls repository', (tester) async {
    await pumpDetail(tester);

    // Default portion (Mediana) ×1 → increase to 1.5.
    await tester.tap(find.byKey(const Key('amountIncrease')));
    await tester.pump();
    expect(find.text('1,5'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addToDiary')));
    await tester.pumpAndSettle();

    final sent = diary.added.single;
    expect(sent.clientId, 'client-uuid-1');
    expect(sent.mealType, MealType.lunch);
    expect(sent.date, '2026-12-07');
    expect(sent.foodId, 'food-apple');
    final amount = sent.amount as PortionAmount;
    expect(amount.portionId, 'p-medium');
    expect(amount.quantity, 1.5);
    // Shows the nutrients returned by the backend (fake: 52 kcal × 270 g).
    expect(find.byKey(const Key('addedCard')), findsOneWidget);
    expect(find.text('140 kcal'), findsOneWidget);
  });

  testWidgets('add with grams and another meal', (tester) async {
    await pumpDetail(tester);

    await tester.tap(find.byKey(const Key('portion_grams')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('gramsField')), '150');
    await tester.tap(find.byKey(const Key('meal_dinner')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('addToDiary')));
    await tester.pumpAndSettle();

    final sent = diary.added.single;
    expect((sent.amount as GramsAmount).grams, 150);
    expect(sent.mealType, MealType.dinner);
    expect(sent.toJson().containsKey('portionId'), isFalse);
  });

  testWidgets('invalid grams disables add', (tester) async {
    await pumpDetail(tester);
    await tester.tap(find.byKey(const Key('portion_grams')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('gramsField')), '0');
    await tester.pump();

    final button = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('addToDiary')),
    );
    expect(button.onPressed, isNull);
    expect(diary.added, isEmpty);
  });

  testWidgets('a recipe found through search is logged with origin recipe', (
    tester,
  ) async {
    const portion = Portion(id: 'p-r', label: 'Porción (1/2)', grams: 100);
    const recipeFood = FoodDetail(
      id: 'food-recipe',
      name: 'Arroz con maní',
      source: FoodSource(
        code: 'RECIPE',
        label: 'Tu receta',
        isSynthetic: false,
      ),
      energyKcalPer100g: 221,
      defaultPortion: portion,
      nutrientsPer100g: Nutrients(energyKcal: 221),
      portions: [portion],
    );
    diary = FakeDiaryRepository(foods: [recipeFood]);
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpScreen(
      tester,
      const FoodDetailScreen(
        foodId: 'food-recipe',
        meal: MealType.lunch,
        date: '2026-12-07',
      ),
      overrides: [
        foodRepositoryProvider.overrideWithValue(
          FakeFoodRepository(foods: [recipeFood]),
        ),
        diaryRepositoryProvider.overrideWithValue(diary),
        clientIdGeneratorProvider.overrideWithValue(() => 'client-uuid-2'),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addToDiary')));
    await tester.pumpAndSettle();
    expect(diary.added.single.origin, EntryOrigin.recipe);
  });
}
