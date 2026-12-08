import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../data/recipe_providers.dart';

/// The user's recipes; opening one allows logging a serving to [meal]/[date].
class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key, required this.meal, required this.date});

  final MealType meal;
  final String date;

  String get _queryParams => 'meal=${meal.name}&date=$date';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final recipes = ref.watch(recipesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recipesTitle),
        actions: [
          IconButton(
            key: const Key('openShopping'),
            tooltip: l10n.shoppingTitle,
            onPressed: () => context.push('/shopping'),
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('recipeNew'),
        onPressed: () => context.push('/recipes/new?$_queryParams'),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.recipeNew),
      ),
      body: SafeArea(
        child: recipes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(recipesProvider),
          ),
          data: (items) => items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      l10n.recipesEmpty,
                      key: const Key('recipesEmpty'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(recipesProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const Divider(indent: 16, endIndent: 16),
                    itemBuilder: (context, i) {
                      final r = items[i];
                      return ListTile(
                        key: Key('recipe_${r.id}'),
                        minVerticalPadding: 12,
                        leading: const Icon(Icons.menu_book_rounded),
                        title: Text(r.name),
                        subtitle: Text(
                          l10n.recipeSummaryLine(
                            r.servings,
                            formatGrams(r.portionGrams, locale),
                            formatKcal(r.energyKcalPerPortion, locale),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            context.push('/recipes/${r.id}?$_queryParams'),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
