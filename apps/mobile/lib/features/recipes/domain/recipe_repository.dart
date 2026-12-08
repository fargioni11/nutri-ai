import 'recipe.dart';

abstract interface class RecipeRepository {
  Future<List<RecipeSummary>> list();
  Future<RecipeDetail> get(String id);
  Future<RecipeDetail> create(RecipeInput input);
  Future<RecipeDetail> update(String id, RecipeInput input);
  Future<void> delete(String id);
}
