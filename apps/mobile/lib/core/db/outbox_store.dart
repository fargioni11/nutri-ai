import 'dart:convert';

import 'package:drift/drift.dart';

import '../network/app_failure.dart';
import 'app_database.dart';

enum OutboxKind {
  diaryEntry,
  hydrationEntry,
  shoppingPut,
  shoppingDelete;

  static const diary = {diaryEntry, hydrationEntry};
  static const shopping = {shoppingPut, shoppingDelete};
}

/// Sends one pending item to the backend. Throws [AppFailure] on failure.
typedef OutboxSender = Future<void> Function(
  OutboxKind kind,
  Map<String, dynamic> payload,
);

class FlushResult {
  const FlushResult({
    required this.sent,
    required this.dropped,
    required this.remaining,
    required this.affectedDates,
  });

  static const empty = FlushResult(
    sent: 0,
    dropped: 0,
    remaining: 0,
    affectedDates: {},
  );

  final int sent;

  /// Items the backend rejected permanently (4xx); retrying cannot help.
  final int dropped;
  final int remaining;
  final Set<String> affectedDates;
}

/// FIFO queue of idempotent writes. The backend deduplicates by `clientId`,
/// so replaying an item that was actually delivered is harmless.
class OutboxStore {
  OutboxStore(this._db);

  final AppDatabase _db;
  final _inFlight = <String, Future<FlushResult>>{};

  Future<void> enqueue({
    required OutboxKind kind,
    required String clientId,
    required String date,
    required Map<String, dynamic> payload,
  }) async {
    await _db
        .into(_db.outboxEntries)
        .insert(
          OutboxEntriesCompanion.insert(
            kind: kind.name,
            clientId: clientId,
            date: date,
            payload: jsonEncode(payload),
            createdAt: DateTime.now().toUtc(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// Pending items in insertion order, optionally only of some [kinds]
  /// (independent features sync separately).
  Future<List<OutboxEntry>> pending({Set<OutboxKind>? kinds}) {
    final query = _db.select(_db.outboxEntries)
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    if (kinds != null) query.where((t) => _kindIn(t, kinds));
    return query.get();
  }

  Future<int> pendingCount({Set<OutboxKind>? kinds}) =>
      _countQuery(kinds).getSingle().then(_readCount);

  Stream<int> watchPendingCount({Set<OutboxKind>? kinds}) =>
      _countQuery(kinds).watchSingle().map(_readCount);

  Expression<int> get _count => _db.outboxEntries.id.count();

  int _readCount(TypedResult row) => row.read(_count) ?? 0;

  Selectable<TypedResult> _countQuery(Set<OutboxKind>? kinds) {
    final query = _db.selectOnly(_db.outboxEntries)..addColumns([_count]);
    if (kinds != null) query.where(_kindIn(_db.outboxEntries, kinds));
    return query;
  }

  Expression<bool> _kindIn($OutboxEntriesTable t, Set<OutboxKind> kinds) =>
      t.kind.isIn(kinds.map((k) => k.name));

  /// Replays pending items (of [kinds], or all) in insertion order. Stops at
  /// the first retryable failure (still offline / server down) to preserve
  /// ordering. Concurrent calls for the same kinds share one run.
  Future<FlushResult> flush(OutboxSender send, {Set<OutboxKind>? kinds}) {
    final key = kinds == null
        ? '*'
        : (kinds.map((k) => k.name).toList()..sort()).join(',');
    // The callback must not return the removed future: whenComplete would
    // then wait for the very future it is completing (deadlock).
    return _inFlight[key] ??= _flush(send, kinds).whenComplete(() {
      _inFlight.remove(key);
    });
  }

  Future<FlushResult> _flush(OutboxSender send, Set<OutboxKind>? kinds) async {
    final items = await pending(kinds: kinds);
    var sent = 0;
    var dropped = 0;
    final dates = <String>{};
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final kind = OutboxKind.values.byName(item.kind);
      try {
        await send(kind, jsonDecode(item.payload) as Map<String, dynamic>);
        await _delete(item.id);
        sent++;
        dates.add(item.date);
      } on AppFailure catch (failure) {
        if (failure.isRetryable || failure.kind == FailureKind.unauthorized) {
          await _markAttempt(item, failure.toString());
          return FlushResult(
            sent: sent,
            dropped: dropped,
            remaining: items.length - i,
            affectedDates: dates,
          );
        }
        await _delete(item.id);
        dropped++;
        dates.add(item.date);
      }
    }
    return FlushResult(
      sent: sent,
      dropped: dropped,
      remaining: 0,
      affectedDates: dates,
    );
  }

  Future<void> clear() => _db.delete(_db.outboxEntries).go();

  Future<void> _delete(int id) =>
      (_db.delete(_db.outboxEntries)..where((t) => t.id.equals(id))).go();

  Future<void> _markAttempt(OutboxEntry item, String error) =>
      (_db.update(_db.outboxEntries)..where((t) => t.id.equals(item.id))).write(
        OutboxEntriesCompanion(
          attempts: Value(item.attempts + 1),
          lastError: Value(error),
        ),
      );
}
