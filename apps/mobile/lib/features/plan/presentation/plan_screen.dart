import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/models/nutrients.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../foods/presentation/widgets/source_badge.dart';
import '../../recipes/presentation/ingredient_picker.dart';
import '../data/plan_providers.dart';
import '../domain/plan.dart';
import 'plan_entry_editor.dart';

/// Weekly meal plan: plan foods or recipes per day and meal, log them in the
/// diary when eaten, and turn the week into a shopping list.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  /// Per week; reused until a request succeeds so a retry is applied once.
  final _shoppingRequestIds = <String, String>{};

  void _refresh(String from) => ref.invalidate(planWeekProvider(from));

  Future<void> _add(String from, String date) async {
    final food = await showIngredientPicker(context, includeRecipes: true);
    if (food == null || !mounted) return;
    final saved = await showPlanEntryEditor(
      context,
      date: date,
      foodId: food.id,
    );
    if (saved == true) _refresh(from);
  }

  Future<void> _edit(String from, PlanEntry entry) async {
    final saved = await showPlanEntryEditor(
      context,
      date: entry.date,
      foodId: entry.foodId,
      entry: entry,
    );
    if (saved == true) _refresh(from);
  }

  Future<void> _remove(String from, PlanEntry entry) async {
    final l10n = context.l10n;
    final repo = ref.read(planRepositoryProvider);
    try {
      await repo.delete(entry.id);
      _refresh(from);
      if (!mounted) return;
      showMessage(
        context,
        l10n.planRemoved,
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () async {
            await repo.save(
              entry.id,
              PlanEntryInput(
                date: entry.date,
                mealType: entry.mealType,
                foodId: entry.foodId,
                amount: entry.amount,
              ),
            );
            _refresh(from);
          },
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    }
  }

  Future<void> _log(String from, PlanEntry entry) async {
    final l10n = context.l10n;
    try {
      await ref.read(planRepositoryProvider).log(entry.id);
      confirmHaptic(ref);
      _refresh(from);
      ref.invalidate(daySummaryProvider(entry.date));
      if (mounted) showMessage(context, l10n.planLoggedMessage);
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    }
  }

  Future<void> _toShopping(String from) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.planToShopping),
        content: Text(l10n.planToShoppingBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('planToShoppingConfirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.planToShoppingConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final requestId = _shoppingRequestIds[from] ??= ref.read(
      planIdGeneratorProvider,
    )();
    try {
      await ref
          .read(planRepositoryProvider)
          .toShoppingList(requestId, from, PlanLimits.days);
      _shoppingRequestIds.remove(from);
      if (!mounted) return;
      showMessage(
        context,
        l10n.planToShoppingDone,
        action: SnackBarAction(
          label: l10n.shoppingView,
          onPressed: () => context.push('/shopping'),
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final from = ref.watch(selectedPlanWeekProvider);
    final week = ref.read(selectedPlanWeekProvider.notifier);
    final today = toApiDate(ref.watch(todayProvider)());
    final isCurrent = from == toApiDate(startOfWeek(parseApiDate(today)));
    final plan = ref.watch(planWeekProvider(from));
    final fmt = DateFormat.MMMd(locale);
    final range = l10n.planWeekRange(
      fmt.format(parseApiDate(from)),
      fmt.format(parseApiDate(shiftApiDate(from, PlanLimits.days - 1))),
    );
    return Scaffold(
      appBar: AppBar(
        title: Semantics(header: true, child: Text(l10n.planTitle)),
        actions: [
          IconButton(
            key: const Key('planToShopping'),
            tooltip: l10n.planToShopping,
            onPressed: plan.hasValue ? () => _toShopping(from) : null,
            icon: const Icon(Icons.add_shopping_cart_rounded),
          ),
          IconButton(
            key: const Key('openShoppingFromPlan'),
            tooltip: l10n.shoppingTitle,
            onPressed: () => context.push('/shopping'),
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(planWeekProvider(from).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('planPreviousWeek'),
                  tooltip: l10n.planPreviousWeek,
                  onPressed: () => week.shift(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    range,
                    key: const Key('planWeekRange'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!isCurrent)
                  IconButton(
                    tooltip: l10n.planThisWeek,
                    onPressed: week.goToCurrent,
                    icon: const Icon(Icons.today_rounded),
                  ),
                IconButton(
                  key: const Key('planNextWeek'),
                  tooltip: l10n.planNextWeek,
                  onPressed: () => week.shift(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            ...switch (plan) {
              AsyncValue(:final value?) => [
                for (final day in value.days)
                  _DayCard(
                    key: Key('planDay_${day.date}'),
                    day: day,
                    targetKcal: value.targets?.energyKcal,
                    isToday: day.date == today,
                    canLog: day.date.compareTo(today) <= 0,
                    onAdd: () => _add(from, day.date),
                    onEdit: (e) => _edit(from, e),
                    onRemove: (e) => _remove(from, e),
                    onLog: (e) => _log(from, e),
                  ),
                const SizedBox(height: 8),
                Text(
                  l10n.planCalcNote,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              AsyncValue(:final error?) => [
                ErrorView(error: error, onRetry: () => _refresh(from)),
              ],
              _ => [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }
}

enum _EntryAction { log, edit, remove }

class _DayCard extends StatelessWidget {
  const _DayCard({
    super.key,
    required this.day,
    required this.targetKcal,
    required this.isToday,
    required this.canLog,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
    required this.onLog,
  });

  final PlanDay day;
  final num? targetKcal;
  final bool isToday;
  final bool canLog;
  final VoidCallback onAdd;
  final ValueChanged<PlanEntry> onEdit;
  final ValueChanged<PlanEntry> onRemove;
  final ValueChanged<PlanEntry> onLog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    final date = parseApiDate(day.date);
    final kcal = formatKcal(day.totals.energyKcal ?? 0, locale);
    final dateLabel = toBeginningOfSentenceCase(
      DateFormat.MMMMEEEEd(locale).format(date),
    );
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          isToday
                              ? '$dateLabel · ${l10n.planToday}'
                              : dateLabel,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (day.entries.isNotEmpty)
                        Text(
                          targetKcal == null
                              ? l10n.planDayKcal(kcal)
                              : l10n.planDayKcalOfTarget(
                                  kcal,
                                  formatKcal(targetKcal, locale),
                                ),
                          key: Key('planDayKcal_${day.date}'),
                          style: theme.textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: Key('planAdd_${day.date}'),
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded),
                  label: Semantics(
                    label: l10n.planAddSemantics(dateLabel),
                    excludeSemantics: true,
                    child: Text(l10n.planAdd),
                  ),
                ),
              ],
            ),
            if ((day.unknown[NutrientKey.energyKcal] ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Text(
                  l10n.planDayIncomplete,
                  key: Key('planDayIncomplete_${day.date}'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (day.entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.planEmptyDay,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final meal in MealType.values)
              if (day.entriesFor(meal) case final entries
                  when entries.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    mealLabel(l10n, meal),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                for (final e in entries) _entryTile(context, e),
              ],
          ],
        ),
      ),
    );
  }

  Widget _entryTile(BuildContext context, PlanEntry e) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final grams = formatGrams(e.grams, locale);
    final amount = e.portion != null && e.quantity != null
        ? l10n.planPortionAmount(
            formatAmount(e.quantity, locale, maxDecimals: 1),
            e.portion!.label,
            grams,
          )
        : l10n.planGramsAmount(grams);
    return ListTile(
      key: Key('planEntry_${e.id}'),
      contentPadding: EdgeInsets.zero,
      onTap: () => onEdit(e),
      title: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(e.foodName),
          if (e.source.isSynthetic) const DemoBadge(),
        ],
      ),
      subtitle: Text(
        '$amount · ${l10n.planEntryKcal(formatKcal(e.nutrients.energyKcal, locale))}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (e.isLogged)
            Tooltip(
              message: l10n.planLogged,
              child: Icon(
                Icons.check_circle_rounded,
                key: Key('planLogged_${e.id}'),
                color: Theme.of(context).colorScheme.primary,
                semanticLabel: l10n.planLogged,
              ),
            ),
          PopupMenuButton<_EntryAction>(
            key: Key('planMenu_${e.id}'),
            tooltip: l10n.planActions(e.foodName),
            onSelected: (a) => switch (a) {
              _EntryAction.log => onLog(e),
              _EntryAction.edit => onEdit(e),
              _EntryAction.remove => onRemove(e),
            },
            itemBuilder: (_) => [
              if (canLog && !e.isLogged)
                PopupMenuItem(
                  key: const Key('planActionLog'),
                  value: _EntryAction.log,
                  child: Text(l10n.planLog),
                ),
              PopupMenuItem(
                key: const Key('planActionEdit'),
                value: _EntryAction.edit,
                child: Text(l10n.planEdit),
              ),
              PopupMenuItem(
                key: const Key('planActionRemove'),
                value: _EntryAction.remove,
                child: Text(l10n.planRemove),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
