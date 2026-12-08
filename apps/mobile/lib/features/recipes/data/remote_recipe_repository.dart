import '../../../core/models/json_utils.dart';
import '../../../core/network/api_client.dart';
import '../domain/recipe.dart';
import '../domain/recipe_repository.dart';

class RemoteRecipeRepository implements RecipeRepository {
  RemoteRecipeRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<RecipeSummary>> list() async {
    final json = await _api.getJson('/v1/recipes');
    return [
      for (final r in (json['items'] as List<Object?>? ?? const []))
        RecipeSummary.fromJson(asJsonMap(r)),
    ];
  }

  @override
  Future<RecipeDetail> get(String id) async =>
      RecipeDetail.fromJson(await _api.getJson('/v1/recipes/$id'));

  @override
  Future<RecipeDetail> create(RecipeInput input) async => RecipeDetail.fromJson(
    await _api.postJson('/v1/recipes', body: input.toJson()),
  );

  @override
  Future<RecipeDetail> update(String id, RecipeInput input) async =>
      RecipeDetail.fromJson(
        await _api.putJson('/v1/recipes/$id', body: input.toJson()),
      );

  @override
  Future<void> delete(String id) => _api.delete('/v1/recipes/$id');
}
