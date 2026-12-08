import '../../../core/network/api_client.dart';
import '../domain/habits.dart';
import '../domain/habits_repository.dart';

class RemoteHabitsRepository implements HabitsRepository {
  RemoteHabitsRepository(this._api);

  final ApiClient _api;

  @override
  Future<HabitWeek> week(String from) async => HabitWeek.fromJson(
    await _api.getJson('/v1/habits', query: {'from': from}),
  );

  @override
  Future<void> configure(
    HabitKind kind, {
    required bool active,
    required int targetDays,
  }) => _api.putJson(
    '/v1/habits/${kind.wireName}',
    body: {'active': active, 'targetDays': targetDays},
  );

  @override
  Future<void> setCheckin(HabitKind kind, String date, {required bool done}) {
    final path = '/v1/habits/${kind.wireName}/checkins/$date';
    return done ? _api.putJson(path) : _api.delete(path);
  }
}
