import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/theme/app_theme.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/diary/presentation/diary_providers.dart';
import 'package:nutri_ai/features/foods/data/food_providers.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/features/recipes/data/recipe_providers.dart';
import 'package:nutri_ai/features/recipes/domain/recipe.dart';
import 'package:nutri_ai/features/recipes/domain/recipe_repository.dart';
import 'package:nutri_ai/features/recipes/presentation/recipe_detail_screen.dart';
import 'package:nutri_ai/features/recipes/presentation/recipe_editor_screen.dart';
import 'package:nutri_ai/features/recipes/presentation/recipes_screen.dart';
import 'package:nutri_ai/l10n/app_localizations.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

const recipeSource = FoodSource(
  code: 'RECIPE',
  label: 'Tu receta',
  isSynthetic: false,
);

const rice = FoodDetail(
  id: 'f-rice',
  name: 'Arroz blanco cocido',
  source: demoSource,
  energyKcalPer100g: 130,
  defaultPortion: Portion(id: 'p-cup', label: 'Taza', grams: 160),
  nutrientsPer100g: Nutrients(energyKcal: 130),
);
const peanuts = FoodDetail(
  id: 'f-peanuts',
  name: 'Maní tostado',
  source: demoSource,
  energyKcalPer100g: 585,
  nutrientsPer100g: Nutrients(energyKcal: 585),
);
const recipePortion = Portion(
  id: 'p-recipe',
  label: 'Porción (1/2)',
  grams: 100,
);
const recipeFood = FoodDetail(
  id: 'f-recipe',
  name: 'Arroz con maní',
  source: recipeSource,
  state: 'prepared',
  energyKcalPer100g: 221,
  defaultPortion: recipePortion,
  nutrientsPer100g: Nutrients(energyKcal: 221),
  portions: [recipePortion],
);

const detailFixture = RecipeDetail(
  id: 'r1',
  foodId: 'f-recipe',
  name: 'Arroz con maní',
  servings: 2,
  rawWeightG: 200,
  finalWeightG: 200,
  portion: recipePortion,
  ingredients: [
    RecipeIngredient(
      id: 'i1',
      foodId: 'f-rice',
      name: 'Arroz blanco cocido',
      source: demoSource,
      grams: 160,
      nutrients: Nutrients(energyKcal: 208),
    ),
    RecipeIngredient(
      id: 'i2',
      foodId: 'f-peanuts',
      name: 'Maní tostado',
      source: demoSource,
      grams: 40,
      nutrients: Nutrients(energyKcal: 234),
    ),
  ],
  totals: Nutrients(energyKcal: 442, proteinG: 13.9, fiberG: 0.6),
  unknown: {
    NutrientKey.energyKcal: 0,
    NutrientKey.proteinG: 0,
    NutrientKey.carbsG: 0,
    NutrientKey.fatG: 0,
    NutrientKey.fiberG: 1,
    NutrientKey.sugarG: 0,
    NutrientKey.saturatedFatG: 0,
    NutrientKey.sodiumMg: 0,
  },
  nutrientsPer100g: Nutrients(energyKcal: 221, proteinG: 7),
  nutrientsPerPortion: Nutrients(energyKcal: 221, proteinG: 7),
);

class FakeRecipeRepository implements RecipeRepository {
  FakeRecipeRepository({this.recipes = const [], this.failure});

  List<RecipeSummary> recipes;
  Object? failure;
  RecipeInput? created;
  (String, RecipeInput)? updated;
  final deleted = <String>[];

  @override
  Future<List<RecipeSummary>> list() async => recipes;

  @override
  Future<RecipeDetail> get(String id) async => detailFixture;

  @override
  Future<RecipeDetail> create(RecipeInput input) async {
    if (failure != null) throw failure!;
    created = input;
    return detailFixture;
  }

  @override
  Future<RecipeDetail> update(String id, RecipeInput input) async {
    if (failure != null) throw failure!;
    updated = (id, input);
    return detailFixture;
  }

  @override
  Future<void> delete(String id) async => deleted.add(id);
}

void main() {
  late FakeRecipeRepository recipes;
  late FakeDiaryRepository diary;
  late FakeFoodRepository foods;

  setUp(() {
    recipes = FakeRecipeRepository();
    diary = FakeDiaryRepository(foods: [rice, peanuts, recipeFood]);
    foods = FakeFoodRepository(foods: [rice, peanuts, recipeFood]);
  });

  /// Mounts [initial] under a GoRouter with stub destinations.
  Future<void> pumpAt(WidgetTester tester, String initial) async {
    tester.view.physicalSize = const Size(390 * 3, 2200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('HOME')),
        GoRoute(
          path: '/start',
          builder: (context, _) => TextButton(
            onPressed: () => context.push(initial),
            child: const Text('START'),
          ),
        ),
        GoRoute(
          path: '/recipes',
          builder: (_, _) =>
              const RecipesScreen(meal: MealType.dinner, date: '2026-12-07'),
        ),
        GoRoute(
          path: '/recipes/new',
          builder: (_, _) => const RecipeEditorScreen(
            meal: MealType.dinner,
            date: '2026-12-07',
          ),
        ),
        GoRoute(
          path: '/recipes/:id',
          builder: (_, state) => RecipeDetailScreen(
            recipeId: state.pathParameters['id']!,
            meal: MealType.dinner,
            date: '2026-12-07',
          ),
        ),
        GoRoute(
          path: '/recipes/:id/edit',
          builder: (_, state) => RecipeEditorScreen(
            recipeId: state.pathParameters['id']!,
            meal: MealType.dinner,
            date: '2026-12-07',
          ),
        ),
      ],
    );
    final List<Override> overrides = [
      ...baseOverrides(),
      recipeRepositoryProvider.overrideWithValue(recipes),
      diaryRepositoryProvider.overrideWithValue(diary),
      foodRepositoryProvider.overrideWithValue(foods),
      clientIdGeneratorProvider.overrideWithValue(() => 'cid-1'),
    ];
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: overrides,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('START'));
    await tester.pumpAndSettle();
  }

  group('list', () {
    testWidgets('empty state invites creating a recipe', (tester) async {
      await pumpAt(tester, '/recipes');
      expect(find.byKey(const Key('recipesEmpty')), findsOneWidget);
      expect(find.byKey(const Key('recipeNew')), findsOneWidget);
    });

    testWidgets('shows servings, portion grams and kcal per portion', (
      tester,
    ) async {
      recipes.recipes = const [
        RecipeSummary(
          id: 'r1',
          foodId: 'f-recipe',
          name: 'Arroz con maní',
          servings: 2,
          portionGrams: 100,
          energyKcalPerPortion: 221,
          ingredientCount: 2,
        ),
      ];
      await pumpAt(tester, '/recipes');
      expect(
        find.text('2 porciones de 100 g · 221 kcal por porción'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('recipe_r1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recipeYield')), findsOneWidget);
    });
  });

  group('detail', () {
    testWidgets('shows backend values, flags unknown nutrients, lists '
        'ingredient contributions', (tester) async {
      await pumpAt(tester, '/recipes/r1');
      expect(find.text('Rinde 2 porciones de 100 g'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('portion_energyKcal'))).data,
        '221 kcal',
      );
      // Unknown fiber is never shown as 0.
      expect(
        tester.widget<Text>(find.byKey(const Key('portion_fiberG'))).data,
        '—',
      );
      expect(find.byKey(const Key('recipeIncomplete')), findsOneWidget);
      expect(find.textContaining('no informa fibra'), findsOneWidget);
      expect(find.text('160 g · 208 kcal'), findsOneWidget);
    });

    testWidgets('logs servings of the derived food with origin recipe', (
      tester,
    ) async {
      await pumpAt(tester, '/recipes/r1');
      await tester.tap(find.byKey(const Key('recipeQtyIncrease')));
      await tester.pump();
      expect(find.text('1,5 porciones'), findsOneWidget);
      await tester.tap(find.byKey(const Key('recipeLog')));
      await tester.pumpAndSettle();

      final entry = diary.added.single;
      expect(entry.foodId, 'f-recipe');
      expect(entry.origin, EntryOrigin.recipe);
      expect(entry.mealType, MealType.dinner);
      final amount = entry.amount as PortionAmount;
      expect(amount.portionId, 'p-recipe');
      expect(amount.quantity, 1.5);
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('delete asks for confirmation and goes back', (tester) async {
      await pumpAt(tester, '/recipes/r1');
      await tester.tap(find.byKey(const Key('recipeDelete')));
      await tester.pumpAndSettle();
      expect(
        find.text('Lo que ya registraste en tu diario se conserva.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('recipeDeleteConfirm')));
      await tester.pumpAndSettle();
      expect(recipes.deleted, ['r1']);
      expect(find.text('START'), findsOneWidget);
    });
  });

  group('editor', () {
    testWidgets('creates a recipe from picked ingredients (recipes excluded)', (
      tester,
    ) async {
      await pumpAt(tester, '/recipes/new');
      await tester.enterText(
        find.byKey(const Key('recipeName')),
        'Arroz con maní',
      );
      await tester.tap(find.byKey(const Key('servingsIncrease')));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);

      // Pick rice: default grams come from its default portion.
      await tester.tap(find.byKey(const Key('recipeAddIngredient')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('ingredientSearch')), 'arr');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      // The recipe's own derived food matches "arr" but is not offered.
      expect(find.byKey(const Key('ingredient_f-recipe')), findsNothing);
      await tester.tap(find.byKey(const Key('ingredient_f-rice')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('ingredientGrams_0')))
            .controller!
            .text,
        '160',
      );

      // Pick peanuts: no portion ⇒ 100 g, then adjust to 40,5.
      await tester.tap(find.byKey(const Key('recipeAddIngredient')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('ingredientSearch')), 'man');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ingredient_f-peanuts')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('ingredientGrams_1')),
        '40,5',
      );
      await tester.enterText(
        find.byKey(const Key('recipeCookedWeight')),
        '300',
      );

      await tester.tap(find.byKey(const Key('recipeSave')));
      await tester.pumpAndSettle();

      final input = recipes.created!;
      expect(input.name, 'Arroz con maní');
      expect(input.servings, 2);
      expect(input.cookedWeightG, 300);
      expect(input.ingredients.map((i) => (i.foodId, i.grams)), [
        ('f-rice', 160),
        ('f-peanuts', 40.5),
      ]);
      expect(input.toJson()['cookedWeightG'], 300);
      // Lands on the saved recipe's detail.
      expect(find.byKey(const Key('recipeYield')), findsOneWidget);
    });

    testWidgets(
      'validates name, ingredients and grams before calling the API',
      (tester) async {
        await pumpAt(tester, '/recipes/new');
        await tester.tap(find.byKey(const Key('recipeSave')));
        await tester.pumpAndSettle();
        expect(find.text('Agregá al menos un ingrediente.'), findsOneWidget);
        expect(recipes.created, isNull);

        await tester.enterText(find.byKey(const Key('recipeName')), 'Guiso');
        await tester.tap(find.byKey(const Key('recipeAddIngredient')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('ingredientSearch')),
          'arr',
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('ingredient_f-rice')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('ingredientGrams_0')), '0');
        await tester.enterText(
          find.byKey(const Key('recipeCookedWeight')),
          '0',
        );
        await tester.tap(find.byKey(const Key('recipeSave')));
        await tester.pumpAndSettle();
        expect(find.text('Entre 0,01 y 5000 g'), findsOneWidget);
        expect(find.text('Entre 1 y 20000 g'), findsOneWidget);
        expect(recipes.created, isNull);
      },
    );

    testWidgets('edits an existing recipe: prefilled, remove, update', (
      tester,
    ) async {
      await pumpAt(tester, '/recipes/r1/edit');
      expect(find.text('Editar receta'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('recipeName')))
            .controller!
            .text,
        'Arroz con maní',
      );
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ingredientRemove_1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('recipeSave')));
      await tester.pumpAndSettle();

      final (id, input) = recipes.updated!;
      expect(id, 'r1');
      expect(input.ingredients.map((i) => i.foodId), ['f-rice']);
      expect(input.cookedWeightG, isNull);
      expect(find.text('START'), findsOneWidget);
    });

    testWidgets('unsaved changes ask before leaving', (tester) async {
      await pumpAt(tester, '/recipes/new');
      await tester.enterText(find.byKey(const Key('recipeName')), 'Borrador');
      await tester.pump();
      // System back (gesture/button): must be intercepted by PopScope.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar cambios?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('recipeDiscardConfirm')));
      await tester.pumpAndSettle();
      expect(find.text('START'), findsOneWidget);
    });

    testWidgets('backend yield rejection is explained', (tester) async {
      recipes.failure = const AppFailure(
        kind: FailureKind.validation,
        status: 422,
        code: 'YIELD_OUT_OF_RANGE',
      );
      await pumpAt(tester, '/recipes/r1/edit');
      await tester.tap(find.byKey(const Key('recipeSave')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('El peso final no es coherente'),
        findsOneWidget,
      );
      expect(find.text('Editar receta'), findsOneWidget);
    });
  });
}
