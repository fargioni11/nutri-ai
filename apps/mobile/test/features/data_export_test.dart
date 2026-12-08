import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/settings/data/data_export.dart';

import '../helpers/fake_http_adapter.dart';

DataExportRepository repoWith(FakeHttpAdapter adapter) => DataExportRepository(
  ApiClient(
    createAuthenticatedDio(
      baseUrl: 'http://test',
      storage: InMemoryTokenStorage(
        tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
      ),
      onSessionExpired: () {},
      adapter: adapter,
    ),
  ),
);

void main() {
  test('downloads the export bytes with the server filename', () async {
    final adapter = FakeHttpAdapter(
      (options, _) async => const FakeResponse(
        200,
        {'formatVersion': 1, 'diary': []},
        {
          'content-disposition':
              'attachment; filename="nutri-ai-export-2026-12-07.json"',
        },
      ),
    );
    final file = await repoWith(adapter).download();
    expect(adapter.requests.single.path, '/v1/me/export');
    expect(file.filename, 'nutri-ai-export-2026-12-07.json');
    expect(String.fromCharCodes(file.bytes), '{"formatVersion":1,"diary":[]}');
  });

  test('a missing or unsafe filename falls back to a dated name', () async {
    for (final header in [
      <String, String>{},
      {'content-disposition': 'attachment; filename="../../etc/passwd"'},
    ]) {
      final file = await repoWith(
        FakeHttpAdapter((_, _) async => FakeResponse(200, const {}, header)),
      ).download(now: DateTime(2026, 12, 7));
      expect(file.filename, 'nutri-ai-export-2026-12-07.json');
    }
  });

  test('errors keep their problem code although the body is bytes', () async {
    final repo = repoWith(
      FakeHttpAdapter(
        (_, _) async => const FakeResponse(429, {
          'status': 429,
          'code': 'RATE_LIMITED',
          'title': 'Too many requests',
        }),
      ),
    );
    await expectLater(
      repo.download(),
      throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'RATE_LIMITED')),
    );
  });
}
