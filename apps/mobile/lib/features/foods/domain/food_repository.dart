import 'food.dart';

abstract interface class FoodRepository {
  Future<FoodPage> search(String query, {String? cursor, int limit = 20});
  Future<FoodDetail> getFood(String id);

  /// 404 `FOOD_NOT_FOUND` when neither the catalog nor Open Food Facts has it.
  Future<FoodDetail> getByBarcode(String code);
  Future<FoodDetail> createFood(CreateFoodInput input);
}
