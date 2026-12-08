import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/models/meal_type.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/diary_models.dart';

IconData mealIcon(MealType meal) => switch (meal) {
  MealType.breakfast => Icons.free_breakfast_rounded,
  MealType.lunch => Icons.lunch_dining_rounded,
  MealType.dinner => Icons.dinner_dining_rounded,
  MealType.snack => Icons.apple_rounded,
};

class MealSection extends StatelessWidget {
  const MealSection({
    super.key,
    required this.meal,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    this.readOnly = false,
  });

  final MealSummary meal;
  final VoidCallback onAdd;
  final ValueChanged<DiaryEntry> onEdit;
  final ValueChanged<DiaryEntry> onDelete;

  /// True when showing cached (offline) data: edits are disabled.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = context.localeName;
    final name = mealLabel(l10n, meal.mealType);
    return Card(
      key: Key('meal_${meal.mealType.name}'),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    mealIcon(meal.mealType),
                    size: 20,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(name, style: theme.textTheme.titleMedium),
                  ),
                ),
                Text(
                  l10n.kcalValue(formatKcal(meal.totals.energyKcal, locale)),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (meal.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                l10n.mealEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final entry in meal.entries)
              _EntryTile(
                entry: entry,
                readOnly: readOnly,
                onEdit: () => onEdit(entry),
                onDelete: () => onDelete(entry),
              ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: Key('addTo_${meal.mealType.name}'),
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.addFoodToMeal(name)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.readOnly,
    required this.onEdit,
    required this.onDelete,
  });

  final DiaryEntry entry;
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    final portion = entry.portion;
    final quantity = entry.quantity;
    final amount = portion != null && quantity != null
        ? l10n.entryPortion(
            formatAmount(quantity, locale, maxDecimals: 2),
            portion.label,
            formatGrams(entry.grams, locale),
          )
        : l10n.entryGrams(formatGrams(entry.grams, locale));
    final subtitle = [
      if (entry.food.brand != null && entry.food.brand!.isNotEmpty)
        entry.food.brand!,
      amount,
    ].join(' · ');
    final tile = ListTile(
      key: Key('entry_${entry.id}'),
      onTap: readOnly ? null : onEdit,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(entry.food.name),
      subtitle: Text(subtitle),
      trailing: Text(
        l10n.kcalValue(formatKcal(entry.nutrients.energyKcal, locale)),
        style: theme.textTheme.bodyLarge,
      ),
    );
    if (readOnly) return tile;
    return Dismissible(
      key: ValueKey('dismiss_${entry.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        color: theme.colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      child: Semantics(hint: l10n.editEntryHint, child: tile),
    );
  }
}
