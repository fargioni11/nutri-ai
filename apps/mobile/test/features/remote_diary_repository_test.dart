import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/db/app_database.dart';
import 'package:nutri_ai/core/db/day_cache_store.dart';
import 'package:nutri_ai/core/db/outbox_store.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/diary/data/remote_diary_repository.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fixtures.dart';

void main() {
  late AppDatabase db;
  late FakeHttpAdapter adapter;
  late RemoteDiaryRepository repo;
  late OutboxStore outbox;
  final posted = <Map<String, dynamic>>[];

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    posted.clear();
    db = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(db);
    adapter = FakeHttpAdapter((options, body) async {
      if (options.path == '/v1/diary/entries' && options.method == 'POST') {
        final map = Map<String, dynamic>.from(body! as Map);
        posted.add(map);
        final json = daySummaryJsonWithUnknowns();
        final entry = Map<String, dynamic>.from(
          ((json['meals'] as List).first as Map)['entries'][0] as Map,
        )..['clientId'] = map['clientId'];
        return FakeResponse(201, entry);
      }
      if (options.path == '/v1/hydration/entries') {
        posted.add(Map<String, dynamic>.from(body! as Map));
        return FakeResponse(201, {
          'id': 'w9',
          'clientId': (body as Map)['clientId'],
          'date': body['date'],
          'amountMl': body['amountMl'],
          'createdAt': '2026-12-07T10:00:00.000Z',
        });
      }
      if (options.path.startsWith('/v1/diary/days/')) {
        return FakeResponse(200, daySummaryJsonWithUnknowns());
      }
      return const FakeResponse(404);
    });
    repo = RemoteDiaryRepository(
      api: ApiClient(
        createAuthenticatedDio(
          baseUrl: 'http://test',
          storage: InMemoryTokenStorage(
            tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
          ),
          onSessionExpired: () {},
          adapter: adapter,
        ),
      ),
      cache: DayCacheStore(db),
      outbox: outbox,
    );
  });

  tearDown(() => db.close());

  NewDiaryEntry entry(String clientId) => NewDiaryEntry(
    clientId: clientId,
    date: '2026-12-07',
    mealType: MealType.breakfast,
    foodId: 'f1',
    amount: const GramsAmount(80),
  );

  test('online add returns the backend entry', () async {
    final result = await repo.addEntry(entry('c-online'));
    expect(result, isA<WriteDone<DiaryEntry>>());
    final value = (result as WriteDone<DiaryEntry>).value;
    expect(value.clientId, 'c-online');
    expect(value.nutrients.energyKcal, 300);
    expect(await outbox.pending(), isEmpty);
  });

  test('offline add is queued and flushed in order on next getDay', () async {
    adapter.offline = true;
    expect(await repo.addEntry(entry('c1')), isA<WriteQueued<DiaryEntry>>());
    expect(
      await repo.addWater(clientId: 'w1', date: '2026-12-07', amountMl: 250),
      isA<WriteQueued<WaterEntry>>(),
    );
    expect(await repo.addEntry(entry('c2')), isA<WriteQueued<DiaryEntry>>());
    expect(await repo.watchPendingCount().first, 3);

    adapter.offline = false;
    final day = await repo.getDay('2026-12-07');

    expect(day.fromCache, isFalse);
    expect(posted.map((p) => p['clientId']), ['c1', 'w1', 'c2']);
    expect(await outbox.pending(), isEmpty);
  });

  test('getDay falls back to cache when offline', () async {
    await repo.getDay('2026-12-07');
    adapter.offline = true;

    final cached = await repo.getDay('2026-12-07');

    expect(cached.fromCache, isTrue);
    expect(cached.cachedAt, isNotNull);
    expect(cached.summary.totals.fiberG, isNull);
    expect(cached.summary.unknown, isNotEmpty);
  });

  test('getDay offline without cache throws a network failure', () async {
    adapter.offline = true;
    await expectLater(
      repo.getDay('2026-12-01'),
      throwsA(isA<AppFailure>().having((f) => f.isNetwork, 'network', true)),
    );
  });
}
