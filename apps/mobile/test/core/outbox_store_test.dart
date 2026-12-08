import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/db/app_database.dart';
import 'package:nutri_ai/core/db/outbox_store.dart';
import 'package:nutri_ai/core/network/app_failure.dart';

void main() {
  late AppDatabase db;
  late OutboxStore outbox;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(db);
  });

  tearDown(() => db.close());

  Future<void> enqueue(String clientId, {String date = '2026-12-07'}) =>
      outbox.enqueue(
        kind: OutboxKind.diaryEntry,
        clientId: clientId,
        date: date,
        payload: {'clientId': clientId},
      );

  test('flushes items in insertion order and empties the queue', () async {
    await enqueue('a');
    await enqueue('b', date: '2026-12-06');
    await outbox.enqueue(
      kind: OutboxKind.hydrationEntry,
      clientId: 'c',
      date: '2026-12-07',
      payload: {'clientId': 'c', 'amountMl': 250},
    );
    final sent = <String>[];

    final result = await outbox.flush((kind, payload) async {
      sent.add('${kind.name}:${payload['clientId']}');
    });

    expect(sent, ['diaryEntry:a', 'diaryEntry:b', 'hydrationEntry:c']);
    expect(result.sent, 3);
    expect(result.remaining, 0);
    expect(result.affectedDates, {'2026-12-07', '2026-12-06'});
    expect(await outbox.pending(), isEmpty);
  });

  test('duplicate clientId is ignored', () async {
    await enqueue('a');
    await enqueue('a');
    expect(await outbox.pending(), hasLength(1));
  });

  test('stops at first network failure and keeps order', () async {
    await enqueue('a');
    await enqueue('b');
    await enqueue('c');
    final sent = <String>[];

    final result = await outbox.flush((kind, payload) async {
      if (payload['clientId'] == 'b') throw const AppFailure.network();
      sent.add(payload['clientId'] as String);
    });

    expect(sent, ['a']);
    expect(result.sent, 1);
    expect(result.remaining, 2);
    final left = await outbox.pending();
    expect(left.map((e) => e.clientId), ['b', 'c']);
    expect(left.first.attempts, 1);

    final second = await outbox.flush((kind, payload) async {
      sent.add(payload['clientId'] as String);
    });
    expect(second.sent, 2);
    expect(sent, ['a', 'b', 'c']);
    expect(await outbox.pending(), isEmpty);
  });

  test('drops permanently rejected items and continues', () async {
    await enqueue('a');
    await enqueue('b');

    final result = await outbox.flush((kind, payload) async {
      if (payload['clientId'] == 'a') {
        throw const AppFailure(kind: FailureKind.validation, status: 422);
      }
    });

    expect(result.dropped, 1);
    expect(result.sent, 1);
    expect(await outbox.pending(), isEmpty);
  });

  test('watchPendingCount reflects queue size', () async {
    await enqueue('a');
    await enqueue('b');
    expect(await outbox.watchPendingCount().first, 2);
  });
}
