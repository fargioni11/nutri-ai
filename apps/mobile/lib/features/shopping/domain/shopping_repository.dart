import 'shopping_item.dart';

/// Offline-first shopping list: changes apply locally at once and are
/// replayed to the backend; the server copy wins once nothing is pending.
abstract interface class ShoppingRepository {
  /// Current local list (sorted), or null if it was never loaded.
  Stream<List<ShoppingItem>?> watch();

  Stream<int> watchPendingCount();

  /// Pushes pending changes and, if none remain, refreshes from the server.
  Future<ShoppingSyncResult> sync();

  /// Pushes pending changes only (cheap; used after each local change).
  Future<ShoppingSyncResult> push();

  Future<void> save(ShoppingItem item);

  Future<void> delete(Iterable<String> ids);

  /// Online only: quantities are computed by the backend.
  Future<List<ShoppingItem>> addFromRecipes(
    String requestId,
    List<RecipeSelection> recipes,
  );
}
