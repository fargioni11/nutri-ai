import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../diary/domain/diary_models.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../foods/presentation/widgets/nutrients_table.dart';
import '../../foods/presentation/widgets/source_badge.dart';
import '../../shopping/data/shopping_providers.dart';
import '../../shopping/domain/shopping_item.dart';
import '../data/recipe_providers.dart';
import '../domain/recipe.dart';

class RecipeDetailScreen extends ConsumerWidget {
  const RecipeDetailScreen({
    super.key,
    required this.recipeId,
    required this.meal,
    required this.date,
  });

  final String recipeId;
  final MealType meal;
  final String date;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.recipeDeleteConfirmTitle),
        content: Text(l10n.recipeDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('recipeDeleteConfirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.recipeDelete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(recipeRepositoryProvider).delete(recipeId);
      ref.invalidate(recipesProvider);
      if (!context.mounted) return;
      showMessage(context, l10n.recipeDeleted);
      context.pop();
    } catch (e) {
      if (context.mounted) showMessage(context, failureMessage(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final recipe = ref.watch(recipeDetailProvider(recipeId));
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.value?.name ?? ''),
        actions: [
          if (recipe.hasValue) ...[
            IconButton(
              key: const Key('recipeEdit'),
              tooltip: l10n.recipeEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(
                '/recipes/$recipeId/edit?meal=${meal.name}&date=$date',
              ),
            ),
            IconButton(
              key: const Key('recipeDelete'),
              tooltip: l10n.recipeDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: recipe.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(recipeDetailProvider(recipeId)),
          ),
          data: (r) => _RecipeBody(recipe: r, meal: meal, date: date),
        ),
      ),
    );
  }
}

class _RecipeBody extends ConsumerStatefulWidget {
  const _RecipeBody({
    required this.recipe,
    required this.meal,
    required this.date,
  });

  final RecipeDetail recipe;
  final MealType meal;
  final String date;

  @override
  ConsumerState<_RecipeBody> createState() => _RecipeBodyState();
}

class _RecipeBodyState extends ConsumerState<_RecipeBody> {
  static const _step = 0.5;
  static const _maxQuantity = 10.0;
  num _quantity = 1;
  var _logging = false;
  var _addingToList = false;

  /// Reused until a request succeeds, so a retry is never applied twice.
  String? _shoppingRequestId;

  Future<void> _addToShoppingList() async {
    if (_addingToList) return;
    final l10n = context.l10n;
    final actions = ref.read(shoppingActionsProvider);
    final requestId = _shoppingRequestId ??= actions.newId();
    setState(() => _addingToList = true);
    try {
      await actions.addFromRecipes(requestId, [
        RecipeSelection(
          recipeId: widget.recipe.id,
          servings: widget.recipe.servings,
        ),
      ]);
      _shoppingRequestId = null;
      if (!mounted) return;
      showMessage(
        context,
        l10n.shoppingFromRecipesDone,
        action: SnackBarAction(
          label: l10n.shoppingView,
          onPressed: () => context.push('/shopping'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showMessage(
        context,
        e is AppFailure && e.isNetwork
            ? l10n.shoppingNeedsConnection
            : failureMessage(l10n, e),
      );
    } finally {
      if (mounted) setState(() => _addingToList = false);
    }
  }

  Future<void> _log() async {
    if (_logging) return;
    final l10n = context.l10n;
    final actions = ref.read(diaryActionsProvider);
    setState(() => _logging = true);
    try {
      final result = await actions.addEntry(
        NewDiaryEntry(
          clientId: actions.newClientId(),
          date: widget.date,
          mealType: widget.meal,
          foodId: widget.recipe.foodId,
          amount: PortionAmount(
            portionId: widget.recipe.portion.id,
            quantity: _quantity,
          ),
          origin: EntryOrigin.recipe,
        ),
      );
      confirmHaptic(ref);
      if (!mounted) return;
      showMessage(
        context,
        result is WriteQueued ? l10n.entryQueued : l10n.recipeLogged,
      );
      context.go('/');
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _logging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    final r = widget.recipe;
    final incomplete = r.incompleteNutrients;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text(r.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          l10n.recipeYield(r.servings, formatGrams(r.portion.grams, locale)),
          key: const Key('recipeYield'),
          style: theme.textTheme.bodyLarge,
        ),
        Text(
          '${l10n.recipeWeights(formatGrams(r.rawWeightG, locale), formatGrams(r.finalWeightG, locale))}'
          ' (${r.cookedWeightG != null ? l10n.recipeWeightCooked : l10n.recipeWeightRaw})',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (incomplete.isNotEmpty) ...[
          const SizedBox(height: 12),
          InfoBanner(
            key: const Key('recipeIncomplete'),
            icon: Icons.info_outline_rounded,
            message: l10n.recipeIncomplete(
              incomplete
                  .map((k) => nutrientLabel(l10n, k).toLowerCase())
                  .join(', '),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton.outlined(
                      key: const Key('recipeQtyDecrease'),
                      tooltip: l10n.recipeServingsDecrease,
                      onPressed: _quantity > _step
                          ? () => setState(() => _quantity -= _step)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Text(
                        l10n.recipeLogQuantity(
                          formatAmount(_quantity, locale, maxDecimals: 1),
                        ),
                        key: const Key('recipeQty'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton.outlined(
                      key: const Key('recipeQtyIncrease'),
                      tooltip: l10n.recipeServingsIncrease,
                      onPressed: _quantity < _maxQuantity
                          ? () => setState(() => _quantity += _step)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('recipeLog'),
                  onPressed: _logging ? null : _log,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    l10n.recipeLogButton(mealLabel(l10n, widget.meal)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('recipeAddToShopping'),
          onPressed: _addingToList ? null : _addToShoppingList,
          icon: const Icon(Icons.add_shopping_cart_rounded),
          label: Text(l10n.recipeAddToShopping),
        ),
        const SizedBox(height: 8),
        NutrientsTable(
          title: l10n.recipePerPortion(formatGrams(r.portion.grams, locale)),
          nutrients: r.nutrientsPerPortion,
          keyPrefix: 'portion',
        ),
        NutrientsTable(
          title: l10n.recipePer100g,
          nutrients: r.nutrientsPer100g,
          keyPrefix: 'per100',
        ),
        const SizedBox(height: 8),
        SectionTitle(l10n.recipeIngredientsSection),
        for (final i in r.ingredients)
          ListTile(
            key: Key('recipeIngredient_${i.id}'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(i.name),
                if (i.source.isSynthetic) const DemoBadge(),
              ],
            ),
            subtitle: Text(
              l10n.recipeIngredientLine(
                formatGrams(i.grams, locale),
                formatKcal(i.nutrients.energyKcal, locale),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          l10n.recipeCalcNote,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
