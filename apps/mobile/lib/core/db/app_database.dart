import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Last fetched `DaySummary` JSON per calendar date (offline cache).
class CachedDays extends Table {
  TextColumn get date => text()();
  TextColumn get json => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {date};
}

/// Pending idempotent writes (diary entries, hydration) to replay in order.
class OutboxEntries extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// One of [OutboxKind] names.
  TextColumn get kind => text()();
  TextColumn get clientId => text().unique()();

  /// Calendar date the write affects (to refresh the right day).
  TextColumn get date => text()();
  TextColumn get payload => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Last known JSON of a whole resource (e.g. the shopping list), keyed by name.
class CachedDocuments extends Table {
  TextColumn get key => text()();
  TextColumn get json => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Small key/value store for user preferences.
class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [CachedDays, OutboxEntries, SettingsEntries, CachedDocuments],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'nutri_ai'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(cachedDocuments);
    },
  );
}
