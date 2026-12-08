import '../../../core/models/json_utils.dart';
import '../../../core/network/api_client.dart';
import '../domain/weight.dart';

class RemoteWeightRepository implements WeightRepository {
  RemoteWeightRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<WeightEntry>> list({
    required String from,
    required String to,
  }) async {
    final json = await _api.getJson(
      '/v1/weights',
      query: {'from': from, 'to': to},
    );
    return asJsonList(json['items']).map(WeightEntry.fromJson).toList();
  }

  @override
  Future<WeightEntry> upsert({
    required String date,
    required num weightKg,
    WeightSource source = WeightSource.manual,
  }) async => WeightEntry.fromJson(
    await _api.putJson(
      '/v1/weights/$date',
      body: {'weightKg': weightKg, 'source': source.name},
    ),
  );
}
