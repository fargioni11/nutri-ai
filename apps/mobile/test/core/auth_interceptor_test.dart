import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';

import '../helpers/fake_http_adapter.dart';

void main() {
  late InMemoryTokenStorage storage;
  late FakeHttpAdapter adapter;
  late ApiClient api;
  late int expiredCount;

  const userJson = {
    'id': 'u1',
    'email': 'a@b.co',
    'displayName': null,
    'locale': 'es-AR',
    'onboardingCompleted': true,
  };

  Map<String, dynamic> session(String access, String refresh) => {
    'accessToken': access,
    'refreshToken': refresh,
    'expiresIn': 900,
    'user': userJson,
  };

  setUp(() {
    storage = InMemoryTokenStorage(
      tokens: const AuthTokens(accessToken: 'old', refreshToken: 'r1'),
    );
    expiredCount = 0;
    adapter = FakeHttpAdapter((options, body) async {
      throw StateError('no handler');
    });
    api = ApiClient(
      createAuthenticatedDio(
        baseUrl: 'http://test',
        storage: storage,
        onSessionExpired: () => expiredCount++,
        adapter: adapter,
      ),
    );
  });

  /// `/v1/me` accepts only the token named [valid].
  FakeHandler server({required String valid, bool refreshFails = false}) =>
      (options, body) async {
        if (options.path == '/v1/auth/refresh') {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          if (refreshFails) {
            return const FakeResponse(401, {'code': 'REFRESH_REUSED'});
          }
          expect((body as Map)['refreshToken'], 'r1');
          return FakeResponse(200, session('new', 'r2'));
        }
        final auth = options.headers['Authorization'];
        if (auth == 'Bearer $valid') {
          return const FakeResponse(200, {'user': userJson});
        }
        return const FakeResponse(401, {'code': 'TOKEN_EXPIRED'});
      };

  test('adds bearer token to API calls', () async {
    adapter.handler = server(valid: 'old');
    await api.getJson('/v1/me');
    expect(adapter.requests.single.headers['Authorization'], 'Bearer old');
  });

  test('does not attach token to auth endpoints', () async {
    adapter.handler = (options, body) async =>
        FakeResponse(200, session('a', 'b'));
    await api.postJson('/v1/auth/login', body: {'email': 'x', 'password': 'y'});
    expect(
      adapter.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
  });

  test('on 401 refreshes once, rotates tokens and retries', () async {
    adapter.handler = server(valid: 'new');

    final json = await api.getJson('/v1/me');

    expect(json['user'], isNotNull);
    expect(adapter.countPath('/v1/auth/refresh'), 1);
    expect(adapter.countPath('/v1/me'), 2);
    expect(adapter.requests.last.headers['Authorization'], 'Bearer new');
    expect(storage.tokens?.accessToken, 'new');
    expect(storage.tokens?.refreshToken, 'r2');
    expect(expiredCount, 0);
  });

  test('concurrent 401s trigger a single refresh', () async {
    adapter.handler = server(valid: 'new');

    final results = await Future.wait([
      api.getJson('/v1/me'),
      api.getJson('/v1/me'),
      api.getJson('/v1/me'),
    ]);

    expect(results, hasLength(3));
    expect(adapter.countPath('/v1/auth/refresh'), 1);
    expect(storage.tokens?.refreshToken, 'r2');
  });

  test('refresh failure clears session and reports unauthorized', () async {
    adapter.handler = server(valid: 'never', refreshFails: true);

    await expectLater(
      api.getJson('/v1/me'),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          FailureKind.unauthorized,
        ),
      ),
    );
    expect(storage.tokens, isNull);
    expect(expiredCount, 1);
    expect(adapter.countPath('/v1/auth/refresh'), 1);
  });

  test('retried request failing with 401 again expires the session', () async {
    // Refresh succeeds but the API keeps rejecting: no infinite loop.
    adapter.handler = server(valid: 'never');

    await expectLater(api.getJson('/v1/me'), throwsA(isA<AppFailure>()));
    expect(adapter.countPath('/v1/auth/refresh'), 1);
    expect(adapter.countPath('/v1/me'), 2);
    expect(expiredCount, 1);
    expect(storage.tokens, isNull);
  });

  test('network errors map to AppFailure.network', () async {
    adapter.offline = true;
    await expectLater(
      api.getJson('/v1/me'),
      throwsA(isA<AppFailure>().having((f) => f.isNetwork, 'isNetwork', true)),
    );
  });

  test('a 401 without stored tokens expires immediately', () async {
    await storage.clear();
    adapter.handler = (options, body) async => const FakeResponse(401);
    await expectLater(api.getJson('/v1/me'), throwsA(isA<AppFailure>()));
    expect(adapter.countPath('/v1/auth/refresh'), 0);
    expect(expiredCount, 1);
  });

  test('DioException with AppFailure inner error is unwrapped', () {
    final f = AppFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(),
        error: const AppFailure.network(),
      ),
    );
    expect(f.isNetwork, isTrue);
  });
}
