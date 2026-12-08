import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/recipe.dart';
import '../domain/recipe_repository.dart';
import 'remote_recipe_repository.dart';

final recipeRepositoryProvider = Provider<RecipeRepository>(
  (ref) => RemoteRecipeRepository(ref.watch(apiClientProvider)),
);

final recipesProvider = FutureProvider.autoDispose<List<RecipeSummary>>(
  (ref) => ref.watch(recipeRepositoryProvider).list(),
);

final recipeDetailProvider = FutureProvider.autoDispose
    .family<RecipeDetail, String>(
      (ref, id) => ref.watch(recipeRepositoryProvider).get(id),
    );
