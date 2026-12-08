import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/ai/data/remote_ai_repository.dart';
import 'package:nutri_ai/features/ai/domain/ai_models.dart';

import '../helpers/fake_http_adapter.dart';

Map<String, dynamic> analysisJson({bool? isSimulated = true}) => {
  'analysisId': 'a1',
  'provider': 'mock',
  'isSimulated': ?isSimulated,
  'candidates': [
    {
      'label': 'arroz',
      'preparation': 'hervido',
      'confidence': 'medium',
      'portionGrams': {'min': 120, 'max': 220, 'suggested': 160},
      'matches': [
        {
          'id': 'f-rice',
          'name': 'Arroz blanco cocido',
          'brand': null,
          'state': 'cooked',
          'source': {
            'code': 'SYNTHETIC_DEMO',
            'label': 'Datos demo',
            'reference': null,
            'isSynthetic': true,
          },
          'energyKcalPer100g': 130,
          'defaultPortion': null,
        },
      ],
    },
  ],
  'warnings': ['POSSIBLE_HIDDEN_FAT'],
};

void main() {
  late FakeHttpAdapter adapter;
  late RemoteAiRepository repo;

  setUp(() {
    adapter = FakeHttpAdapter(
      (options, body) async => FakeResponse(200, analysisJson()),
    );
    repo = RemoteAiRepository(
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
  });

  test('analyzeText posts JSON {text} and parses candidates', () async {
    Object? sent;
    adapter.handler = (options, body) async {
      sent = body;
      return FakeResponse(200, analysisJson());
    };
    final result = await repo.analyzeText('arroz con pollo');

    expect(sent, {'text': 'arroz con pollo'});
    expect(adapter.requests.single.path, '/v1/ai/meal-analysis');
    expect(result.isSimulated, isTrue);
    expect(result.warnings, ['POSSIBLE_HIDDEN_FAT']);
    final c = result.candidates.single;
    expect(c.label, 'arroz');
    expect(c.preparation, 'hervido');
    expect(c.confidence, AiConfidence.medium);
    expect(c.portionGrams.suggested, 160);
    expect(c.matches.single.id, 'f-rice');
    expect(c.matches.single.source.isSynthetic, isTrue);
  });

  test('analyzeImage sends multipart with the image field', () async {
    Object? sent;
    adapter.handler = (options, body) async {
      sent = body;
      return FakeResponse(200, analysisJson());
    };
    final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
    await repo.analyzeImage(jpeg, filename: 'plate.jpg');

    final request = adapter.requests.single;
    expect(request.contentType, startsWith('multipart/form-data; boundary='));
    expect(sent, isA<String>());
    expect(sent as String, contains('name="image"; filename="plate.jpg"'));
    expect(sent as String, isNot(contains('"text"')));
  });

  test('missing isSimulated is treated as simulated (never as real)', () {
    final parsed = MealAnalysis.fromJson(analysisJson(isSimulated: null));
    expect(parsed.isSimulated, isTrue);
  });

  test('AI errors keep their problem code', () async {
    adapter.handler = (options, body) async => const FakeResponse(429, {
      'type': 'about:blank',
      'title': 'Too Many Requests',
      'status': 429,
      'code': 'AI_DAILY_LIMIT',
      'detail': 'Daily analysis limit reached.',
    });
    await expectLater(
      repo.analyzeText('x'),
      throwsA(
        isA<AppFailure>().having((f) => f.code, 'code', 'AI_DAILY_LIMIT'),
      ),
    );
  });
}
