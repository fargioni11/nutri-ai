import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/core/utils/dates.dart';
import 'package:nutri_ai/features/plan/data/remote_plan_repository.dart';
import 'package:nutri_ai/features/plan/domain/plan.dart';
import 'package:nutri_ai/features/plan/presentation/plan_entry_editor.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fixtures.dart';

Map<String, dynamic> planEntryJson({
  String id = 'pe1',
  String date = '2026-12-08',
  Object? portion,
  num? quantity,
  num? kcal = 94,
  String? diaryEntryId,
}) => {
  'id': id,
  'date': date,
  'mealType': 'dinner',
  'food': {
    'id': 'food-apple',
    'name': 'Manzana',
    'brand': null,
    'source': demoSource.toJson(),
  },
  'grams': 180,
  'portion': portion,
  'quantity': quantity,
  'nutrients': {'energyKcal': kcal, 'proteinG': 0.5},
  'diaryEntryId': diaryEntryId,
};

void main() {
  test('startOfWeek returns the Monday of the week', () {
    expect(startOfWeek(DateTime(2026, 12, 7)), DateTime(2026, 12, 7)); // Mon
    expect(startOfWeek(DateTime(2026, 12, 13)), DateTime(2026, 12, 7)); // Sun
    expect(startOfWeek(DateTime(2027, 1, 1)), DateTime(2026, 12, 28)); // Fri
  });

  test('plainGrams is parseable: no grouping, at most 2 decimals', () {
    expect(plainGrams(1000), '1000');
    expect(plainGrams(180.0), '180');
    expect(plainGrams(33.3333), '33.33');
  });

  test('PlanEntryInput sends grams or portion × quantity', () {
    expect(
      const PlanEntryInput(
        date: '2026-12-08',
        mealType: MealType.lunch,
        foodId: 'f',
        amount: PlanGrams(240),
      ).toJson(),
      {'date': '2026-12-08', 'mealType': 'lunch', 'foodId': 'f', 'grams': 240},
    );
    expect(
      const PlanEntryInput(
        date: '2026-12-08',
        mealType: MealType.dinner,
        foodId: 'f',
        amount: PlanPortion(portionId: 'p', quantity: 1.5),
      ).toJson(),
      {
        'date': '2026-12-08',
        'mealType': 'dinner',
        'foodId': 'f',
        'portionId': 'p',
        'quantity': 1.5,
      },
    );
  });

  test('parses a range; unknown stays null and logged is exposed', () {
    final range = PlanRange.fromJson({
      'from': '2026-12-07',
      'to': '2026-12-13',
      'targets': testTargets.toJson(),
      'days': [
        {
          'date': '2026-12-08',
          'totals': {'energyKcal': 94},
          'unknown': {'energyKcal': 1, 'fiberG': 0},
          'entries': [
            planEntryJson(
              portion: {'id': 'p-medium', 'label': 'Mediana', 'grams': 180},
              quantity: 1,
              kcal: null,
              diaryEntryId: 'd1',
            ),
          ],
        },
      ],
    });
    final day = range.days.single;
    expect(day.unknown, {NutrientKey.energyKcal: 1});
    final e = day.entriesFor(MealType.dinner).single;
    expect(e.nutrients.energyKcal, isNull);
    expect(e.isLogged, isTrue);
    expect(e.amount, isA<PlanPortion>());
    expect(range.targets?.energyKcal, 2000);
    expect(day.entriesFor(MealType.lunch), isEmpty);
  });

  test('remote repository hits the contract paths', () async {
    final adapter = FakeHttpAdapter((options, body) async {
      final path = options.path;
      if (path == '/v1/plan' && options.method == 'GET') {
        return const FakeResponse(200, {
          'from': '2026-12-07',
          'to': '2026-12-13',
          'targets': null,
          'days': [],
        });
      }
      if (path == '/v1/plan/entries/pe1' && options.method == 'PUT') {
        return FakeResponse(200, planEntryJson());
      }
      if (path == '/v1/plan/entries/pe1/log') {
        return FakeResponse(201, {
          'entry': planEntryJson(diaryEntryId: 'd1'),
          'diaryEntry': {
            'id': 'd1',
            'clientId': 'pe1',
            'date': '2026-12-08',
            'mealType': 'dinner',
            'origin': 'plan',
            'food': {
              'id': 'food-apple',
              'name': 'Manzana',
              'brand': null,
              'source': demoSource.toJson(),
            },
            'grams': 180,
            'portion': null,
            'quantity': null,
            'nutrients': {'energyKcal': 94},
            'createdAt': '2026-12-08T12:00:00.000Z',
          },
        });
      }
      if (path == '/v1/plan/shopping-list') {
        return const FakeResponse(200, {
          'items': [{}, {}],
        });
      }
      if (options.method == 'DELETE') return const FakeResponse(204);
      return const FakeResponse(404);
    });
    final repo = RemotePlanRepository(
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
    await repo.range('2026-12-07');
    expect(adapter.requests.last.queryParameters, {
      'from': '2026-12-07',
      'days': 7,
    });
    final saved = await repo.save(
      'pe1',
      const PlanEntryInput(
        date: '2026-12-08',
        mealType: MealType.dinner,
        foodId: 'food-apple',
        amount: PlanGrams(180),
      ),
    );
    expect(saved.id, 'pe1');
    final diary = await repo.log('pe1');
    expect(diary.origin, EntryOrigin.plan);
    expect(diary.clientId, 'pe1');
    expect(await repo.toShoppingList('req', '2026-12-07', 7), 2);
    expect(adapter.requests.last.data, {
      'requestId': 'req',
      'from': '2026-12-07',
      'days': 7,
    });
    await repo.delete('pe1');
    expect(adapter.requests.last.method, 'DELETE');
  });
}
