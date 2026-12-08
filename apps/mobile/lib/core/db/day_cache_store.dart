import 'dart:convert';

import 'app_database.dart';

/// Stores the raw JSON of the last fetched day so it can be shown offline.
class DayCacheStore {
  DayCacheStore(this._db);

  final AppDatabase _db;

  Future<void> save(String date, Map<String, dynamic> json) => _db
      .into(_db.cachedDays)
      .insertOnConflictUpdate(
        CachedDaysCompanion.insert(
          date: date,
          json: jsonEncode(json),
          fetchedAt: DateTime.now().toUtc(),
        ),
      );

  Future<({Map<String, dynamic> json, DateTime fetchedAt})?> read(
    String date,
  ) async {
    final row = await (_db.select(
      _db.cachedDays,
    )..where((t) => t.date.equals(date))).getSingleOrNull();
    if (row == null) return null;
    return (
      json: jsonDecode(row.json) as Map<String, dynamic>,
      fetchedAt: row.fetchedAt,
    );
  }

  Future<void> clearAll() => _db.delete(_db.cachedDays).go();
}
