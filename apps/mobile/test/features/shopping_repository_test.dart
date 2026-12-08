import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/db/app_database.dart';
import 'package:nutri_ai/core/db/day_cache_store.dart';
import 'package:nutri_ai/core/db/document_cache_store.dart';
import 'package:nutri_ai/core/db/outbox_store.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/diary/data/remote_diary_repository.dart';
import 'package:nutri_ai/features/shopping/data/local_first_shopping_repository.dart';
import 'package:nutri_ai/features/shopping/domain/shopping_item.dart';

import '../helpers/fake_http_adapter.dart';

Map<String, dynamic> itemJson(
  String id,
  String label, {
  num? grams,
  bool checked = false,
  String createdAt = '2026-12-07T10:00:00.000Z',
}) => {
  'id': id,
  'label': label,
  'foodId': null,
  'grams': grams,
  'checked': checked,
  'createdAt': createdAt,
  'updatedAt': createdAt,
};

void main() {
  late AppDatabase db;
  late FakeHttpAdapter adapter;
  late OutboxStore outbox;
  late ApiClient api;
  late LocalFirstShoppingRepository repo;

  /// What the fake server holds.
  late Map<String, Map<String, dynamic>> server;
  var opSeq = 0;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    opSeq = 0;
    server = {'s1': itemJson('s1', 'Yerba', grams: 500)};
    db = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(db);
    adapter = FakeHttpAdapter((options, body) async {
      final path = options.path;
      if (path == '/v1/shopping-list' && options.method == 'GET') {
        return FakeResponse(200, {'items': server.values.toList()});
      }
      if (path.startsWith('/v1/shopping-list/items/')) {
        final id = path.split('/').last;
        if (options.method == 'DELETE') {
          server.remove(id);
          return const FakeResponse(204);
        }
        final b = Map<String, dynamic>.from(body! as Map);
        if (b['label'] == 'too many') {
          return const FakeResponse(422, {'code': 'LIST_FULL'});
        }
        server[id] = {
          ...?server[id],
          ...itemJson(
            id,
            b['label'] as String,
            createdAt: '2026-12-07T12:00:00.000Z',
          ),
          ...b,
        };
        return FakeResponse(200, server[id]);
      }
      if (path == '/v1/shopping-list/from-recipes') {
        server['r1'] = itemJson(
          'r1',
          'Arroz',
          grams: 240,
          createdAt: '2026-12-07T11:00:00.000Z',
        );
        return FakeResponse(200, {'items': server.values.toList()});
      }
      return const FakeResponse(404);
    });
    api = ApiClient(
      createAuthenticatedDio(
        baseUrl: 'http://test',
        storage: InMemoryTokenStorage(
          tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
        ),
        onSessionExpired: () {},
        adapter: adapter,
      ),
    );
    repo = LocalFirstShoppingRepository(
      db: db,
      cache: DocumentCacheStore(db),
      outbox: outbox,
      api: api,
      newId: () => 'op${opSeq++}',
    );
  });

  tearDown(() => db.close());

  ShoppingItem local(String id, String label, {bool checked = false}) {
    final t = DateTime.utc(2026, 12, 7, 12);
    return ShoppingItem(
      id: id,
      label: label,
      checked: checked,
      createdAt: t,
      updatedAt: t,
    );
  }

  Future<List<String>> labels() async =>
      (await repo.watch().first)!.map((i) => i.label).toList();

  test('watch is null until loaded; sync caches the server list', () async {
    expect(await repo.watch().first, isNull);
    final result = await repo.sync();
    expect(result.status, ShoppingSyncStatus.synced);
    expect(await labels(), ['Yerba']);
    expect((await repo.watch().first)!.single.grams, 500);
  });

  test('sync offline keeps the local copy and reports offline', () async {
    await repo.sync();
    adapter.offline = true;
    final result = await repo.sync();
    expect(result.status, ShoppingSyncStatus.offline);
    expect(await labels(), ['Yerba']);
  });

  test('offline changes apply locally, queue, and replay in order', () async {
    await repo.sync();
    adapter.offline = true;
    await repo.save(local('n1', 'Pan'));
    await repo.save(local('n1', 'Pan', checked: true));
    await repo.delete(['s1']);
    expect(await labels(), ['Pan']);
    expect(await repo.watchPendingCount().first, 3);
    expect((await repo.push()).status, ShoppingSyncStatus.offline);

    adapter.offline = false;
    adapter.requests.clear();
    final result = await repo.sync();
    expect(result.status, ShoppingSyncStatus.synced);
    expect(adapter.requests.map((r) => '${r.method} ${r.path}').toList(), [
      'PUT /v1/shopping-list/items/n1',
      'PUT /v1/shopping-list/items/n1',
      'DELETE /v1/shopping-list/items/s1',
      'GET /v1/shopping-list',
    ]);
    expect(server.keys, ['n1']);
    expect(server['n1']!['checked'], isTrue);
    expect(await repo.watchPendingCount().first, 0);
    expect(await labels(), ['Pan']);
  });

  test('a refresh never overwrites changes the server has not seen', () async {
    await repo.sync();
    // The PUT fails (server down) but the GET would succeed.
    adapter.handler = (options, body) async => options.method == 'GET'
        ? FakeResponse(200, {'items': server.values.toList()})
        : const FakeResponse(503);
    await repo.save(local('n1', 'Pan'));
    expect((await repo.sync()).status, ShoppingSyncStatus.offline);
    expect(await labels(), ['Yerba', 'Pan']);
  });

  test('a change the server rejects is dropped and the list resyncs', () async {
    await repo.sync();
    await repo.save(local('n1', 'too many'));
    expect(await labels(), contains('too many'));
    final result = await repo.push();
    expect(result.dropped, 1);
    expect(result.status, ShoppingSyncStatus.synced);
    expect(await labels(), ['Yerba']);
  });

  test(
    'addFromRecipes pushes first, posts once and stores the result',
    () async {
      await repo.sync();
      await repo.save(local('n1', 'Pan'));
      adapter.requests.clear();
      final items = await repo.addFromRecipes('req-1', const [
        RecipeSelection(recipeId: 'rec', servings: 3),
      ]);
      expect(adapter.requests.map((r) => r.method).toList(), ['PUT', 'POST']);
      expect(adapter.requests.last.data, {
        'requestId': 'req-1',
        'recipes': [
          {'recipeId': 'rec', 'servings': 3},
        ],
      });
      expect(items.map((i) => i.label), ['Yerba', 'Arroz', 'Pan']);
      expect(await labels(), ['Yerba', 'Arroz', 'Pan']);
    },
  );

  test('addFromRecipes with unsent changes offline posts nothing', () async {
    adapter.offline = true;
    await repo.save(local('n1', 'Pan'));
    await expectLater(
      repo.addFromRecipes('req-1', const [
        RecipeSelection(recipeId: 'rec', servings: 1),
      ]),
      throwsA(isA<AppFailure>().having((f) => f.isNetwork, 'network', true)),
    );
    expect(
      adapter.countPath('/v1/shopping-list/from-recipes', method: 'POST'),
      0,
    );
  });

  test('diary sync ignores shopping changes and vice versa', () async {
    adapter.offline = true;
    await repo.save(local('n1', 'Pan'));
    final diary = RemoteDiaryRepository(
      api: api,
      cache: DayCacheStore(db),
      outbox: outbox,
    );
    expect(await diary.watchPendingCount().first, 0);
    adapter.offline = false;
    adapter.requests.clear();
    await diary.syncPending();
    expect(adapter.requests, isEmpty);
    expect(await repo.watchPendingCount().first, 1);
  });

  test('pending shopping items sort first, then by creation', () {
    final t = DateTime.utc(2026);
    ShoppingItem it(String id, bool checked, int minute) => ShoppingItem(
      id: id,
      label: id,
      checked: checked,
      createdAt: t.add(Duration(minutes: minute)),
      updatedAt: t,
    );
    expect(
      sortShoppingItems([
        it('c', true, 0),
        it('b', false, 2),
        it('a', false, 1),
      ]).map((i) => i.id),
      ['a', 'b', 'c'],
    );
  });

  test('upgrading a v1 database creates the document cache table', () async {
    final old = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('PRAGMA user_version = 1;');
        },
      ),
    );
    final cache = DocumentCacheStore(old);
    await cache.save('k', {'a': 1});
    expect(await cache.read('k'), {'a': 1});
    await old.close();
  });
}
