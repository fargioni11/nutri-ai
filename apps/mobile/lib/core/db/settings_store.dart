import 'app_database.dart';

class SettingsStore {
  SettingsStore(this._db);

  final AppDatabase _db;

  Future<Map<String, String>> readAll() async {
    final rows = await _db.select(_db.settingsEntries).get();
    return {for (final r in rows) r.key: r.value};
  }

  Future<void> write(String key, String value) => _db
      .into(_db.settingsEntries)
      .insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(key: key, value: value),
      );
}
