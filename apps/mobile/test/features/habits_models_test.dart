import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/habits/data/remote_habits_repository.dart';
import 'package:nutri_ai/features/habits/domain/habits.dart';

import '../helpers/fake_http_adapter.dart';

Map<String, dynamic> weekJson({String today = '2026-12-09'}) => {
  'from': '2026-12-07',
  'to': '2026-12-13',
  'today': today,
  'habits': [
    {
      'kind': 'fiber',
      'mode': 'auto',
      'available': true,
      'active': true,
      'targetDays': 3,
      'days': [
        {'date': '2026-12-07', 'status': 'no_data'},
        {'date': '2026-12-08', 'status': 'not_done'},
        {'date': '2026-12-09', 'status': 'pending'},
      ],
      'doneCount': 0,
      'reached': false,
    },
    {
      'kind': 'sleep', // from a newer server: ignored
      'mode': 'manual',
      'available': true,
      'active': true,
      'targetDays': 3,
      'days': [],
      'doneCount': 0,
      'reached': false,
    },
    {
      'kind': 'vegetables',
      'mode': 'manual',
      'available': true,
      'active': false,
      'targetDays': 4,
      'days': [],
      'doneCount': 0,
      'reached': false,
    },
  ],
};

void main() {
  test('parses statuses, ignores unknown kinds and exposes the active set', () {
    final w = HabitWeek.fromJson(weekJson());
    expect(w.habits.map((h) => h.kind), [
      HabitKind.fiber,
      HabitKind.vegetables,
    ]);
    expect(w.active.single.kind, HabitKind.fiber);
    expect(w.active.single.days.map((d) => d.status), [
      HabitDayStatus.noData,
      HabitDayStatus.notDone,
      HabitDayStatus.pending,
    ]);
    expect(w.habits.last.manual, isTrue);
    expect(w.isPast, isFalse);
    expect(w.isFuture, isFalse);
    expect(HabitWeek.fromJson(weekJson(today: '2026-12-20')).isPast, isTrue);
    expect(HabitWeek.fromJson(weekJson(today: '2026-12-01')).isFuture, isTrue);
  });

  test('remote repository hits the contract paths', () async {
    final adapter = FakeHttpAdapter((options, body) async {
      if (options.method == 'GET') return FakeResponse(200, weekJson());
      if (options.path == '/v1/habits/log_day') {
        return const FakeResponse(200, {
          'kind': 'log_day',
          'active': true,
          'targetDays': 5,
        });
      }
      return const FakeResponse(204);
    });
    final repo = RemoteHabitsRepository(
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
    await repo.week('2026-12-07');
    expect(adapter.requests.last.queryParameters, {'from': '2026-12-07'});
    await repo.configure(HabitKind.logDay, active: true, targetDays: 5);
    expect(adapter.requests.last.data, {'active': true, 'targetDays': 5});
    await repo.setCheckin(HabitKind.vegetables, '2026-12-08', done: true);
    expect(
      '${adapter.requests.last.method} ${adapter.requests.last.path}',
      'PUT /v1/habits/vegetables/checkins/2026-12-08',
    );
    await repo.setCheckin(HabitKind.vegetables, '2026-12-08', done: false);
    expect(adapter.requests.last.method, 'DELETE');
  });
}
