import 'dart:convert';

import 'package:drift/drift.dart';

import 'app_database.dart';

/// Whole-resource JSON cache (offline copy of e.g. the shopping list).
class DocumentCacheStore {
  DocumentCacheStore(this._db);

  final AppDatabase _db;

  Future<void> save(String key, Map<String, dynamic> json) => _db
      .into(_db.cachedDocuments)
      .insertOnConflictUpdate(
        CachedDocumentsCompanion.insert(
          key: key,
          json: jsonEncode(json),
          fetchedAt: DateTime.now().toUtc(),
        ),
      );

  Future<Map<String, dynamic>?> read(String key) async {
    final row = await _byKey(key).getSingleOrNull();
    return row == null ? null : jsonDecode(row.json) as Map<String, dynamic>;
  }

  /// Emits the current JSON (or null if never stored) and every change.
  Stream<Map<String, dynamic>?> watch(String key) => _byKey(key)
      .watchSingleOrNull()
      .map(
        (row) =>
            row == null ? null : jsonDecode(row.json) as Map<String, dynamic>,
      );

  Future<void> clearAll() => _db.delete(_db.cachedDocuments).go();

  SimpleSelectStatement<$CachedDocumentsTable, CachedDocument> _byKey(
    String key,
  ) => _db.select(_db.cachedDocuments)..where((t) => t.key.equals(key));
}
