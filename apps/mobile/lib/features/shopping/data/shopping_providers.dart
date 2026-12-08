import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers.dart';
import '../domain/shopping_item.dart';
import '../domain/shopping_repository.dart';
import 'local_first_shopping_repository.dart';

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => LocalFirstShoppingRepository(
    db: ref.watch(appDatabaseProvider),
    cache: ref.watch(documentCacheStoreProvider),
    outbox: ref.watch(outboxStoreProvider),
    api: ref.watch(apiClientProvider),
  ),
);

/// Item ids / request ids (UUID v4). Overridable in tests.
final shoppingIdGeneratorProvider = Provider<String Function()>(
  (ref) =>
      () => const Uuid().v4(),
);

final shoppingClockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

/// Null until the list has been loaded (or edited) once on this device.
final shoppingItemsProvider = StreamProvider.autoDispose<List<ShoppingItem>?>(
  (ref) => ref.watch(shoppingRepositoryProvider).watch(),
);

final shoppingPendingCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchPendingCount(),
);

/// Pushes queued shopping changes when connectivity returns.
final shoppingSyncCoordinatorProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<bool>>(onlineStatusProvider, (previous, next) async {
    if (previous?.value == false && next.value == true) {
      try {
        await ref.read(shoppingRepositoryProvider).push();
      } on Exception {
        return;
      }
    }
  });
});

/// Local-first mutations: each applies at once, then a best-effort push.
class ShoppingActions {
  ShoppingActions(this._ref);

  final Ref _ref;

  ShoppingRepository get _repo => _ref.read(shoppingRepositoryProvider);
  DateTime _now() => _ref.read(shoppingClockProvider)();
  String newId() => _ref.read(shoppingIdGeneratorProvider)();

  Future<void> add(String label, {num? grams}) {
    final now = _now();
    return _apply(
      () => _repo.save(
        ShoppingItem(
          id: newId(),
          label: label.trim(),
          grams: grams,
          createdAt: now,
          updatedAt: now,
        ),
      ),
    );
  }

  Future<void> setChecked(ShoppingItem item, bool checked) => _apply(
    () => _repo.save(item.copyWith(checked: checked, updatedAt: _now())),
  );

  Future<void> edit(ShoppingItem item, {required String label, num? grams}) =>
      _apply(
        () => _repo.save(
          item.copyWith(
            label: label.trim(),
            grams: () => grams,
            updatedAt: _now(),
          ),
        ),
      );

  /// Re-creates a deleted item with its original id (undo).
  Future<void> restore(ShoppingItem item) => _apply(() => _repo.save(item));

  Future<void> remove(Iterable<ShoppingItem> items) =>
      _apply(() => _repo.delete(items.map((i) => i.id)));

  Future<ShoppingSyncResult> sync() => _repo.sync();

  Future<List<ShoppingItem>> addFromRecipes(
    String requestId,
    List<RecipeSelection> recipes,
  ) => _repo.addFromRecipes(requestId, recipes);

  Future<void> _apply(Future<void> Function() change) async {
    await change();
    // Offline is fine: the change stays queued and is pushed later.
    unawaited(_repo.push().then((_) {}, onError: (_) {}));
  }
}

final shoppingActionsProvider = Provider<ShoppingActions>(ShoppingActions.new);
