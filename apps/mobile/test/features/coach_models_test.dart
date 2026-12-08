import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/l10n/l10n.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/coach/data/remote_coach_repository.dart';
import 'package:nutri_ai/features/coach/domain/coach.dart';
import 'package:nutri_ai/l10n/app_localizations_es.dart';

import '../helpers/fake_http_adapter.dart';

Map<String, dynamic> replyJson({
  String kind = 'coach',
  String? category,
  Object? isSimulated = true,
}) => {
  'kind': kind,
  'category': category,
  'reply': 'Hola',
  'suggestions': ['Ideas de cena', 7, null],
  'memoryProposal': null,
  'provider': 'mock',
  'isSimulated': ?isSimulated,
  'remainingToday': kind == 'coach' ? 19 : null,
};

const settingsJson = {
  'memoryEnabled': true,
  'consentVersion': 'coach-memory-2026-12',
  'consentedAt': '2026-12-07T10:00:00.000Z',
  'memory': [
    {'id': 'm1', 'text': 'Soy vegetariana', 'createdAt': '2026-12-07'},
  ],
  'memoryMaxItems': 20,
  'dailyLimit': 20,
  'usedToday': 3,
  'provider': 'mock',
  'isSimulated': true,
};

void main() {
  test('parses replies; safety categories and a missing flag is simulated', () {
    final r = CoachReply.fromJson(replyJson());
    expect(r.isSafety, isFalse);
    expect(r.suggestions, ['Ideas de cena']); // non-strings dropped
    expect(r.remainingToday, 19);
    expect(
      CoachReply.fromJson(replyJson(isSimulated: null)).isSimulated,
      isTrue,
    );

    final s = CoachReply.fromJson(
      replyJson(kind: 'safety', category: 'eating_disorder'),
    );
    expect(s.isSafety, isTrue);
    expect(s.category, SafetyCategory.eatingDisorder);
    expect(s.remainingToday, isNull);
    expect(SafetyCategory.fromWire('unknown_future'), isNull);
  });

  test('parses settings', () {
    final s = CoachSettings.fromJson(settingsJson);
    expect(s.memoryEnabled, isTrue);
    expect(s.memory.single.text, 'Soy vegetariana');
    expect((s.usedToday, s.dailyLimit, s.memoryMaxItems), (3, 20, 20));
  });

  test('remote repository: contract paths, last 6 turns, locale', () async {
    final adapter = FakeHttpAdapter((options, body) async {
      switch ('${options.method} ${options.path}') {
        case 'POST /v1/coach/messages':
          return FakeResponse(200, replyJson());
        case 'GET /v1/coach/settings' || 'PUT /v1/coach/settings':
          return const FakeResponse(200, settingsJson);
        case 'POST /v1/coach/memory':
          return const FakeResponse(201, {
            'id': 'm2',
            'text': 'Entreno a la mañana',
            'createdAt': '2026-12-07',
          });
      }
      return const FakeResponse(204);
    });
    final repo = RemoteCoachRepository(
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
    final history = [
      for (var i = 0; i < 8; i++)
        i.isEven
            ? ChatMessage.user('u$i')
            : ChatMessage.coach(CoachReply(isSafety: false, reply: 'c$i')),
    ];
    await repo.send('hola', history: history, locale: 'es-AR');
    final sent = adapter.requests.last.data as Map<String, dynamic>;
    expect(sent['message'], 'hola');
    expect(sent['locale'], 'es-AR');
    final turns = sent['history'] as List;
    expect(turns, hasLength(6));
    expect(turns.first, {'role': 'user', 'text': 'u2'});
    expect(turns.last, {'role': 'coach', 'text': 'c7'});

    await repo.send('hola');
    expect((adapter.requests.last.data as Map).containsKey('locale'), isFalse);

    await repo.setMemoryEnabled(false);
    expect(adapter.requests.last.data, {'memoryEnabled': false});
    expect((await repo.addMemory('Entreno a la mañana')).id, 'm2');
    await repo.removeMemory('m1');
    expect(
      '${adapter.requests.last.method} ${adapter.requests.last.path}',
      'DELETE /v1/coach/memory/m1',
    );
    await repo.clearMemory();
    expect(adapter.requests.last.path, '/v1/coach/memory');
  });

  test(
    'coach error codes have their own messages (409 is not "email taken")',
    () {
      final l10n = AppLocalizationsEs();
      AppFailure f(String code, FailureKind kind) =>
          AppFailure(kind: kind, code: code);
      expect(
        failureMessage(l10n, f('MEMORY_DISABLED', FailureKind.conflict)),
        l10n.errorMemoryDisabled,
      );
      expect(
        failureMessage(l10n, f('MEMORY_SENSITIVE', FailureKind.validation)),
        l10n.errorMemorySensitive,
      );
      expect(
        failureMessage(l10n, f('MEMORY_FULL', FailureKind.validation)),
        l10n.errorMemoryFull,
      );
      expect(
        failureMessage(l10n, f('COACH_DAILY_LIMIT', FailureKind.unknown)),
        l10n.errorCoachDailyLimit,
      );
    },
  );
}
