import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../diary/domain/diary_models.dart';
import '../../diary/presentation/diary_providers.dart';
import '../domain/food.dart';
import 'food_providers.dart';
import 'widgets/amount_selector.dart';
import 'widgets/nutrients_table.dart';
import 'widgets/source_badge.dart';

class FoodDetailScreen extends ConsumerWidget {
  const FoodDetailScreen({
    super.key,
    required this.foodId,
    required this.meal,
    required this.date,
    this.origin = EntryOrigin.search,
  });

  final String foodId;
  final MealType meal;
  final String date;
  final EntryOrigin origin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final food = ref.watch(foodDetailProvider(foodId));
    return Scaffold(
      appBar: AppBar(title: Text(food.value?.name ?? '')),
      body: SafeArea(
        child: switch (food) {
          AsyncValue(:final value?) => _FoodDetailBody(
            food: value,
            initialMeal: meal,
            date: date,
            origin: origin,
          ),
          AsyncValue(:final error?) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(foodDetailProvider(foodId)),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _FoodDetailBody extends ConsumerStatefulWidget {
  const _FoodDetailBody({
    required this.food,
    required this.initialMeal,
    required this.date,
    required this.origin,
  });

  final FoodDetail food;
  final MealType initialMeal;
  final String date;
  final EntryOrigin origin;

  @override
  ConsumerState<_FoodDetailBody> createState() => _FoodDetailBodyState();
}

class _FoodDetailBodyState extends ConsumerState<_FoodDetailBody> {
  late MealType _meal = widget.initialMeal;
  late EntryAmount? _amount = AmountSelector.defaultFor(
    widget.food.portions,
    widget.food.defaultPortion,
  );
  var _adding = false;
  DiaryEntry? _added;

  Future<void> _add() async {
    final amount = _amount;
    if (amount == null) return;
    setState(() => _adding = true);
    final l10n = context.l10n;
    final actions = ref.read(diaryActionsProvider);
    try {
      final result = await actions.addEntry(
        NewDiaryEntry(
          clientId: actions.newClientId(),
          date: widget.date,
          mealType: _meal,
          foodId: widget.food.id,
          amount: amount,
          // A recipe's derived food found via search is logged as a recipe.
          origin:
              widget.food.source.code == 'RECIPE' &&
                  widget.origin == EntryOrigin.search
              ? EntryOrigin.recipe
              : widget.origin,
        ),
      );
      confirmHaptic(ref);
      if (!mounted) return;
      switch (result) {
        case WriteDone(:final value):
          setState(() => _added = value);
        case WriteQueued():
          showMessage(context, l10n.entryQueued);
          context.go('/');
      }
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final food = widget.food;
    final added = _added;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(food.name, style: theme.textTheme.headlineSmall),
        if (food.brand != null && food.brand!.isNotEmpty)
          Text(food.brand!, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (food.source.isSynthetic) const DemoBadge(),
            Text(
              l10n.sourceLabel(food.source.label),
              key: const Key('sourceLabel'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        if (food.source.isSynthetic) ...[
          const SizedBox(height: 8),
          Text(l10n.demoDataNote, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 16),
        NutrientsTable(
          title: l10n.nutrientsPer100g,
          nutrients: food.nutrientsPer100g,
        ),
        const SizedBox(height: 20),
        if (added != null)
          _AddedCard(entry: added, onDone: () => context.go('/'))
        else ...[
          AmountSelector(
            portions: food.portions,
            initial: _amount,
            onChanged: (a) => setState(() => _amount = a),
          ),
          const SizedBox(height: 16),
          MealSelector(
            value: _meal,
            onChanged: (m) => setState(() => _meal = m),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('addToDiary'),
            onPressed: _adding || _amount == null ? null : _add,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addToDiary),
          ),
        ],
      ],
    );
  }
}

class _AddedCard extends StatelessWidget {
  const _AddedCard({required this.entry, required this.onDone});

  final DiaryEntry entry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = context.nutritionColors;
    final locale = context.localeName;
    final n = entry.nutrients;
    return Card(
      key: const Key('addedCard'),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.addedTitle(mealLabel(l10n, entry.mealType)),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.kcalValue(formatKcal(n.energyKcal, locale)),
                key: const Key('addedKcal'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.energy,
                ),
              ),
              Text(
                '${l10n.protein} ${formatGrams(n.proteinG, locale)} g · '
                '${l10n.carbs} ${formatGrams(n.carbsG, locale)} g · '
                '${l10n.fat} ${formatGrams(n.fatG, locale)} g',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.addedNutrients(formatGrams(entry.grams, locale)),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('addedDone'),
                onPressed: onDone,
                child: Text(l10n.done),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
