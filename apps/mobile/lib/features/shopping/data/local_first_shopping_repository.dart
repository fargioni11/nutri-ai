import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/document_cache_store.dart';
import '../../../core/db/outbox_store.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/app_failure.dart';
import '../domain/shopping_item.dart';
import '../domain/shopping_repository.dart';

/// Local cache + outbox. A local change writes the cache and enqueues the
/// matching idempotent request in ONE transaction; a refresh replaces the
/// cache only if (atomically) no shopping change is still pending, so a
/// server copy can never erase a change it has not seen.
class LocalFirstShoppingRepository implements ShoppingRepository {
  LocalFirstShoppingRepository({
    required this._db,
    required this._cache,
    required this._outbox,
    required this._api,
    String Function()? newId,
  }) : _newId = newId ?? (() => const Uuid().v4());

  static const cacheKey = 'shopping-list';
  static const _base = '/v1/shopping-list';

  final AppDatabase _db;
  final DocumentCacheStore _cache;
  final OutboxStore _outbox;
  final ApiClient _api;
  final String Function() _newId;

  @override
  Stream<List<ShoppingItem>?> watch() =>
      _cache.watch(cacheKey).map((json) => json == null ? null : _parse(json));

  @override
  Stream<int> watchPendingCount() =>
      _outbox.watchPendingCount(kinds: OutboxKind.shopping);

  @override
  Future<ShoppingSyncResult> push() async {
    final flushed = await _outbox.flush(_send, kinds: OutboxKind.shopping);
    if (flushed.remaining > 0) {
      return const ShoppingSyncResult(ShoppingSyncStatus.offline);
    }
    if (flushed.dropped > 0) {
      // The local copy shows changes the server refused: resync now.
      final refreshed = await _refresh();
      return ShoppingSyncResult(refreshed.status, dropped: flushed.dropped);
    }
    return const ShoppingSyncResult(ShoppingSyncStatus.synced);
  }

  @override
  Future<ShoppingSyncResult> sync() async {
    final flushed = await _outbox.flush(_send, kinds: OutboxKind.shopping);
    if (flushed.remaining > 0) {
      return const ShoppingSyncResult(ShoppingSyncStatus.offline);
    }
    final refreshed = await _refresh();
    return ShoppingSyncResult(refreshed.status, dropped: flushed.dropped);
  }

  Future<ShoppingSyncResult> _refresh() async {
    final Map<String, dynamic> json;
    try {
      json = await _api.getJson(_base);
    } on AppFailure catch (failure) {
      if (failure.isNetwork) {
        return const ShoppingSyncResult(ShoppingSyncStatus.offline);
      }
      rethrow;
    }
    await _replaceIfNothingPending(json);
    return const ShoppingSyncResult(ShoppingSyncStatus.synced);
  }

  @override
  Future<void> save(ShoppingItem item) => _db.transaction(() async {
    final items = {for (final i in await _localItems()) i.id: i};
    items[item.id] = item;
    await _store(items.values);
    await _outbox.enqueue(
      kind: OutboxKind.shoppingPut,
      clientId: _newId(),
      date: '',
      payload: {'id': item.id, 'item': item.toInputJson()},
    );
  });

  @override
  Future<void> delete(Iterable<String> ids) => _db.transaction(() async {
    final remove = ids.toSet();
    if (remove.isEmpty) return;
    final items = await _localItems();
    await _store(items.where((i) => !remove.contains(i.id)));
    for (final id in remove) {
      await _outbox.enqueue(
        kind: OutboxKind.shoppingDelete,
        clientId: _newId(),
        date: '',
        payload: {'id': id},
      );
    }
  });

  @override
  Future<List<ShoppingItem>> addFromRecipes(
    String requestId,
    List<RecipeSelection> recipes,
  ) async {
    // The server merges into pending items, so it must see local changes first.
    final pushed = await push();
    if (pushed.status == ShoppingSyncStatus.offline) {
      throw const AppFailure.network();
    }
    final json = await _api.postJson(
      '$_base/from-recipes',
      body: {
        'requestId': requestId,
        'recipes': [for (final r in recipes) r.toJson()],
      },
    );
    await _replaceIfNothingPending(json);
    return _parse(json);
  }

  Future<void> _send(OutboxKind kind, Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    switch (kind) {
      case OutboxKind.shoppingPut:
        await _api.putJson('$_base/items/$id', body: payload['item']);
      case OutboxKind.shoppingDelete:
        await _api.delete('$_base/items/$id');
      case OutboxKind.diaryEntry || OutboxKind.hydrationEntry:
        throw StateError('not a shopping kind: $kind');
    }
  }

  Future<void> _replaceIfNothingPending(Map<String, dynamic> json) =>
      _db.transaction(() async {
        if (await _outbox.pendingCount(kinds: OutboxKind.shopping) > 0) return;
        await _store(_parse(json));
      });

  Future<List<ShoppingItem>> _localItems() async {
    final json = await _cache.read(cacheKey);
    return json == null ? const [] : _parse(json);
  }

  Future<void> _store(Iterable<ShoppingItem> items) => _cache.save(cacheKey, {
    'items': [for (final i in items) i.toJson()],
  });

  static List<ShoppingItem> _parse(Map<String, dynamic> json) =>
      sortShoppingItems(asJsonList(json['items']).map(ShoppingItem.fromJson));
}
