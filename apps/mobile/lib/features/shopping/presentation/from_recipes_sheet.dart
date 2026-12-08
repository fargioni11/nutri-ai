import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../recipes/data/recipe_providers.dart';
import '../../recipes/domain/recipe.dart';
import '../data/shopping_providers.dart';
import '../domain/shopping_item.dart';

/// Lets the user pick recipes and servings; returns true if items were added.
Future<bool?> showFromRecipesSheet(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FromRecipesSheet(),
    );

/// Pick recipes and servings; quantities are computed by the backend.
class FromRecipesSheet extends ConsumerStatefulWidget {
  const FromRecipesSheet({super.key});

  @override
  ConsumerState<FromRecipesSheet> createState() => _FromRecipesSheetState();
}

class _FromRecipesSheetState extends ConsumerState<FromRecipesSheet> {
  static const _step = 0.5;

  /// Stable across retries so a request that did reach the server is not
  /// applied twice.
  late final String _requestId = ref.read(shoppingActionsProvider).newId();
  final _servings = <String, num>{};
  var _submitting = false;
  String? _error;

  Future<void> _submit() async {
    if (_servings.isEmpty || _submitting) return;
    final l10n = context.l10n;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(shoppingActionsProvider).addFromRecipes(_requestId, [
        for (final e in _servings.entries)
          RecipeSelection(recipeId: e.key, servings: e.value),
      ]);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e is AppFailure && e.isNetwork
            ? l10n.shoppingNeedsConnection
            : failureMessage(l10n, e);
      });
    }
  }

  void _toggle(RecipeSummary r, bool selected) => setState(() {
    if (selected && _servings.length < ShoppingLimits.recipesMax) {
      _servings[r.id] = r.servings;
    } else {
      _servings.remove(r.id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final recipes = ref.watch(recipesProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.shoppingFromRecipesTitle,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(l10n.shoppingFromRecipesHint),
              const SizedBox(height: 8),
              Flexible(
                child: recipes.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => ErrorView(
                    error: e,
                    onRetry: () => ref.invalidate(recipesProvider),
                  ),
                  data: (items) => items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.shoppingNoRecipes,
                            key: const Key('shoppingNoRecipes'),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView(
                          shrinkWrap: true,
                          children: [for (final r in items) _row(r)],
                        ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('shoppingFromRecipesError'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('shoppingFromRecipesSubmit'),
                onPressed: _servings.isEmpty || _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(l10n.shoppingFromRecipesSubmit(_servings.length)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(RecipeSummary r) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final servings = _servings[r.id];
    return Column(
      children: [
        CheckboxListTile(
          key: Key('shoppingRecipe_${r.id}'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: servings != null,
          onChanged: _submitting ? null : (v) => _toggle(r, v ?? false),
          title: Text(r.name),
        ),
        if (servings != null)
          Row(
            children: [
              const SizedBox(width: 48),
              IconButton(
                key: Key('shoppingServingsDecrease_${r.id}'),
                tooltip: l10n.recipeServingsDecrease,
                onPressed: servings > ShoppingLimits.servingsMin
                    ? () => setState(() => _servings[r.id] = servings - _step)
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Text(
                  l10n.shoppingServings(
                    formatAmount(servings, locale, maxDecimals: 1),
                  ),
                  key: Key('shoppingServings_${r.id}'),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                key: Key('shoppingServingsIncrease_${r.id}'),
                tooltip: l10n.recipeServingsIncrease,
                onPressed: servings < ShoppingLimits.servingsMax
                    ? () => setState(() => _servings[r.id] = servings + _step)
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
      ],
    );
  }
}
