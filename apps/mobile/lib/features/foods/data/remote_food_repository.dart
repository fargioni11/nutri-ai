import '../../../core/network/api_client.dart';
import '../domain/food.dart';
import '../domain/food_repository.dart';

class RemoteFoodRepository implements FoodRepository {
  RemoteFoodRepository(this._api);

  final ApiClient _api;

  @override
  Future<FoodPage> search(
    String query, {
    String? cursor,
    int limit = 20,
  }) async {
    final json = await _api.getJson(
      '/v1/foods',
      query: {'q': query, 'limit': limit, 'cursor': ?cursor},
    );
    return FoodPage.fromJson(json);
  }

  @override
  Future<FoodDetail> getFood(String id) async =>
      FoodDetail.fromJson(await _api.getJson('/v1/foods/$id'));

  @override
  Future<FoodDetail> getByBarcode(String code) async =>
      FoodDetail.fromJson(await _api.getJson('/v1/foods/barcode/$code'));

  @override
  Future<FoodDetail> createFood(CreateFoodInput input) async =>
      FoodDetail.fromJson(
        await _api.postJson('/v1/foods', body: input.toJson()),
      );
}
