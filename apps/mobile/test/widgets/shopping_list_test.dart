import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/features/recipes/data/recipe_providers.dart';
import 'package:nutri_ai/features/recipes/domain/recipe.dart';
import 'package:nutri_ai/features/recipes/presentation/recipe_detail_screen.dart';
import 'package:nutri_ai/features/shopping/data/shopping_providers.dart';
import 'package:nutri_ai/features/shopping/domain/shopping_item.dart';
import 'package:nutri_ai/features/shopping/domain/shopping_repository.dart';
import 'package:nutri_ai/features/shopping/presentation/shopping_list_screen.dart';

import '../helpers/pump.dart';
import 'recipes_test.dart' show FakeRecipeRepository;

final t0 = DateTime.utc(2026, 12, 7, 10);

ShoppingItem item(
  String id,
  String label, {
  num? grams,
  bool checked = false,
}) => ShoppingItem(
  id: id,
  label: label,
  grams: grams,
  checked: checked,
  createdAt: t0,
  updatedAt: t0,
);

class FakeShoppingRepository implements ShoppingRepository {
  FakeShoppingRepository({
    this.items,
    this.syncStatus = ShoppingSyncStatus.synced,
    this.pending = 0,
  });

  List<ShoppingItem>? items;
  ShoppingSyncStatus syncStatus;
  int pending;
  Object? fromRecipesFailure;
  final saved = <ShoppingItem>[];
  final deleted = <String>[];
  final fromRecipesCalls = <(String, List<RecipeSelection>)>[];
  final _changes = StreamController<List<ShoppingItem>?>.broadcast();

  void _emit() => _changes.add(items);

  @override
  Stream<List<ShoppingItem>?> watch() async* {
    yield items;
    yield* _changes.stream;
  }

  @override
  Stream<int> watchPendingCount() => Stream.value(pending);

  @override
  Future<ShoppingSyncResult> sync() async => ShoppingSyncResult(syncStatus);

  @override
  Future<ShoppingSyncResult> push() async => ShoppingSyncResult(syncStatus);

  @override
  Future<void> save(ShoppingItem item) async {
    saved.add(item);
    final map = {for (final i in items ?? <ShoppingItem>[]) i.id: i};
    map[item.id] = item;
    items = sortShoppingItems(map.values);
    _emit();
  }

  @override
  Future<void> delete(Iterable<String> ids) async {
    deleted.addAll(ids);
    items = items?.where((i) => !ids.contains(i.id)).toList();
    _emit();
  }

  @override
  Future<List<ShoppingItem>> addFromRecipes(
    String requestId,
    List<RecipeSelection> recipes,
  ) async {
    fromRecipesCalls.add((requestId, recipes));
    if (fromRecipesFailure != null) throw fromRecipesFailure!;
    items = [...?items, item('r-rice', 'Arroz blanco cocido', grams: 240)];
    _emit();
    return items!;
  }
}

const summary = RecipeSummary(
  id: 'r1',
  foodId: 'f-recipe',
  name: 'Arroz con maní',
  servings: 2,
  portionGrams: 100,
  ingredientCount: 2,
);

void main() {
  late FakeShoppingRepository shopping;
  late FakeRecipeRepository recipes;
  var ids = 0;

  setUp(() {
    ids = 0;
    shopping = FakeShoppingRepository(
      items: [item('a', 'Yerba', grams: 500), item('b', 'Pan', checked: true)],
    );
    recipes = FakeRecipeRepository(recipes: const [summary]);
  });

  List<Override> overrides() => [
    shoppingRepositoryProvider.overrideWithValue(shopping),
    recipeRepositoryProvider.overrideWithValue(recipes),
    shoppingIdGeneratorProvider.overrideWithValue(() => 'id-${ids++}'),
    shoppingClockProvider.overrideWithValue(() => t0),
  ];

  Future<void> pump(WidgetTester tester, [Widget? screen]) async {
    tester.view.physicalSize = const Size(390 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpScreen(
      tester,
      screen ?? const ShoppingListScreen(),
      overrides: overrides(),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('groups pending and bought items with amounts', (tester) async {
    await pump(tester);
    expect(find.text('Para comprar'), findsOneWidget);
    expect(find.text('Comprado'), findsOneWidget);
    expect(find.text('Yerba'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);
    final pan = tester.widget<CheckboxListTile>(
      find.byKey(const Key('shoppingItem_b')),
    );
    expect(pan.value, isTrue);
    expect(find.byKey(const Key('shoppingStatus')), findsNothing);
  });

  testWidgets('adds an item locally; empty input shows an error', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('shoppingAddSubmit')));
    await tester.pumpAndSettle();
    expect(find.text('Escribí qué querés comprar.'), findsOneWidget);
    expect(shopping.saved, isEmpty);

    await tester.enterText(
      find.byKey(const Key('shoppingAddField')),
      '  Leche ',
    );
    await tester.tap(find.byKey(const Key('shoppingAddSubmit')));
    await tester.pumpAndSettle();
    expect(shopping.saved.single.label, 'Leche');
    expect(shopping.saved.single.id, 'id-0');
    expect(shopping.saved.single.grams, isNull);
    expect(find.text('Leche'), findsOneWidget);
  });

  testWidgets('checking an item saves its full state', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('shoppingItem_a')));
    await tester.pumpAndSettle();
    expect(shopping.saved.single.id, 'a');
    expect(shopping.saved.single.checked, isTrue);
    expect(shopping.saved.single.grams, 500);
  });

  testWidgets('swipe removes with undo restoring the same item', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(
      find.byKey(const Key('shoppingItem_a')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(shopping.deleted, ['a']);
    expect(find.text('Yerba'), findsNothing);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(shopping.saved.single.id, 'a');
    expect(find.text('Yerba'), findsOneWidget);
  });

  testWidgets('clear bought asks for confirmation', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('shoppingClearChecked')));
    await tester.pumpAndSettle();
    expect(
      find.text('¿Quitar 1 producto comprado de la lista?'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('shoppingClearCheckedConfirm')));
    await tester.pumpAndSettle();
    expect(shopping.deleted, ['b']);
    final clear = tester.widget<IconButton>(
      find.byKey(const Key('shoppingClearChecked')),
    );
    expect(clear.onPressed, isNull);
  });

  testWidgets('edit validates grams and allows clearing the amount', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('shoppingEdit_a')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('shoppingEditGrams')), '0');
    await tester.tap(find.byKey(const Key('shoppingEditSave')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ingresá una cantidad'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('shoppingEditGrams')), '250,5');
    await tester.enterText(
      find.byKey(const Key('shoppingEditLabel')),
      'Yerba suave',
    );
    await tester.tap(find.byKey(const Key('shoppingEditSave')));
    await tester.pumpAndSettle();
    expect(shopping.saved.last.label, 'Yerba suave');
    expect(shopping.saved.last.grams, 250.5);

    await tester.tap(find.byKey(const Key('shoppingEdit_a')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('shoppingEditGrams')), '');
    await tester.tap(find.byKey(const Key('shoppingEditSave')));
    await tester.pumpAndSettle();
    expect(shopping.saved.last.grams, isNull);
  });

  testWidgets('offline without a local copy explains and still allows adding', (
    tester,
  ) async {
    shopping
      ..items = null
      ..syncStatus = ShoppingSyncStatus.offline;
    await pump(tester);
    expect(find.textContaining('al menos una vez'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.enterText(find.byKey(const Key('shoppingAddField')), 'Café');
    await tester.tap(find.byKey(const Key('shoppingAddSubmit')));
    await tester.pumpAndSettle();
    expect(find.text('Café'), findsOneWidget);
  });

  testWidgets('shows pending changes', (tester) async {
    shopping.pending = 2;
    await pump(tester);
    expect(find.textContaining('2 cambios sin sincronizar'), findsOneWidget);
  });

  testWidgets('empty list shows guidance', (tester) async {
    shopping.items = const [];
    await pump(tester);
    expect(find.byKey(const Key('shoppingEmpty')), findsOneWidget);
  });

  group('from recipes', () {
    testWidgets('sends chosen servings; retry reuses the request id', (
      tester,
    ) async {
      shopping.fromRecipesFailure = const AppFailure.network();
      await pump(tester);
      await tester.tap(find.byKey(const Key('shoppingFromRecipes')));
      await tester.pumpAndSettle();
      final submit = find.byKey(const Key('shoppingFromRecipesSubmit'));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);

      await tester.tap(find.byKey(const Key('shoppingRecipe_r1')));
      await tester.pumpAndSettle();
      expect(find.text('2 porciones'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shoppingServingsIncrease_r1')));
      await tester.pumpAndSettle();
      expect(find.text('2,5 porciones'), findsOneWidget);

      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(
        find.text('Para sumar recetas necesitás conexión.'),
        findsOneWidget,
      );

      shopping.fromRecipesFailure = null;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(shopping.fromRecipesCalls, hasLength(2));
      expect(shopping.fromRecipesCalls.map((c) => c.$1).toSet(), hasLength(1));
      final sel = shopping.fromRecipesCalls.last.$2.single;
      expect(sel.recipeId, 'r1');
      expect(sel.servings, 2.5);
      expect(
        find.text('Agregamos los ingredientes a tu lista.'),
        findsOneWidget,
      );
      expect(find.text('Arroz blanco cocido'), findsOneWidget);
    });

    testWidgets('no recipes yet', (tester) async {
      recipes.recipes = const [];
      await pump(tester);
      await tester.tap(find.byKey(const Key('shoppingFromRecipes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shoppingNoRecipes')), findsOneWidget);
    });
  });

  testWidgets('recipe detail adds the whole recipe to the list', (
    tester,
  ) async {
    await pump(
      tester,
      const RecipeDetailScreen(
        recipeId: 'r1',
        meal: MealType.dinner,
        date: '2026-12-07',
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('recipeAddToShopping')));
    await tester.tap(find.byKey(const Key('recipeAddToShopping')));
    await tester.pumpAndSettle();
    final call = shopping.fromRecipesCalls.single;
    expect(call.$2.single.recipeId, 'r1');
    expect(call.$2.single.servings, 2);
    expect(find.text('Ver lista'), findsOneWidget);
  });
}
