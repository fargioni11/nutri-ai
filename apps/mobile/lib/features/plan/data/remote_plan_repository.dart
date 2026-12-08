import '../../../core/models/json_utils.dart';
import '../../../core/network/api_client.dart';
import '../../diary/domain/diary_models.dart';
import '../domain/plan.dart';
import '../domain/plan_repository.dart';

class RemotePlanRepository implements PlanRepository {
  RemotePlanRepository(this._api);

  final ApiClient _api;

  @override
  Future<PlanRange> range(String from, {int days = PlanLimits.days}) async =>
      PlanRange.fromJson(
        await _api.getJson('/v1/plan', query: {'from': from, 'days': days}),
      );

  @override
  Future<PlanEntry> save(String id, PlanEntryInput input) async =>
      PlanEntry.fromJson(
        await _api.putJson('/v1/plan/entries/$id', body: input.toJson()),
      );

  @override
  Future<void> delete(String id) => _api.delete('/v1/plan/entries/$id');

  @override
  Future<DiaryEntry> log(String id) async {
    final json = await _api.postJson('/v1/plan/entries/$id/log');
    return DiaryEntry.fromJson(asJsonMap(json['diaryEntry']));
  }

  @override
  Future<int> toShoppingList(String requestId, String from, int days) async {
    final json = await _api.postJson(
      '/v1/plan/shopping-list',
      body: {'requestId': requestId, 'from': from, 'days': days},
    );
    return asJsonList(json['items']).length;
  }
}
