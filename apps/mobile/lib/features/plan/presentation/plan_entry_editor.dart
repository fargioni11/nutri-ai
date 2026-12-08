import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../foods/data/food_providers.dart';
import '../../foods/domain/food.dart';
import '../data/plan_providers.dart';
import '../domain/plan.dart';

/// Editable text for grams: no grouping, at most 2 decimals, `.` separator
/// (the field also accepts `,`).
String plainGrams(num value) {
  final rounded = (value * 100).round() / 100;
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toString();
}

final _planFoodProvider = FutureProvider.autoDispose.family<FoodDetail, String>(
  (ref, id) => ref.watch(foodRepositoryProvider).getFood(id),
);

/// Opens the editor for a new item ([foodId] on [date]) or an existing
/// [entry]. Resolves to true when saved.
Future<bool?> showPlanEntryEditor(
  BuildContext context, {
  required String date,
  required String foodId,
  PlanEntry? entry,
  MealType meal = MealType.lunch,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: PlanEntryEditor(
      date: date,
      foodId: foodId,
      entry: entry,
      initialMeal: entry?.mealType ?? meal,
    ),
  ),
);

class PlanEntryEditor extends ConsumerStatefulWidget {
  const PlanEntryEditor({
    super.key,
    required this.date,
    required this.foodId,
    this.entry,
    required this.initialMeal,
  });

  final String date;
  final String foodId;
  final PlanEntry? entry;
  final MealType initialMeal;

  @override
  ConsumerState<PlanEntryEditor> createState() => _PlanEntryEditorState();
}

class _PlanEntryEditorState extends ConsumerState<PlanEntryEditor> {
  late MealType _meal = widget.initialMeal;
  final _grams = TextEditingController();
  bool? _byPortion;
  String? _portionId;
  num _quantity = 1;
  String? _gramsError;
  String? _error;
  var _saving = false;

  /// Reused across retries: a lost response never creates a duplicate item.
  late final String _id =
      widget.entry?.id ?? ref.read(planIdGeneratorProvider)();

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  /// Initial amount, once the food (and its portions) is known.
  void _initAmount(FoodDetail food) {
    if (_byPortion != null) return;
    final entryAmount = widget.entry?.amount;
    final portions = food.portions;
    switch (entryAmount) {
      case PlanPortion(:final portionId, :final quantity)
          when portions.any((p) => p.id == portionId):
        _byPortion = true;
        _portionId = portionId;
        _quantity = quantity;
      case PlanGrams(:final grams):
        _byPortion = false;
        _grams.text = plainGrams(grams);
      default:
        _byPortion = portions.isNotEmpty;
        _portionId = (food.defaultPortion ?? portions.firstOrNull)?.id;
        if (!_byPortion!) _grams.text = '100';
    }
  }

  PlanAmount? _amount() {
    final l10n = context.l10n;
    if (_byPortion == true && _portionId != null) {
      return PlanPortion(portionId: _portionId!, quantity: _quantity);
    }
    final value = num.tryParse(_grams.text.trim().replaceAll(',', '.'));
    final ok =
        value != null &&
        value >= PlanLimits.gramsMin &&
        value <= PlanLimits.gramsMax;
    setState(() => _gramsError = ok ? null : l10n.planGramsInvalid);
    return ok ? PlanGrams(value) : null;
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = _amount();
    if (amount == null) return;
    final l10n = context.l10n;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(planRepositoryProvider)
          .save(
            _id,
            PlanEntryInput(
              date: widget.date,
              mealType: _meal,
              foodId: widget.foodId,
              amount: amount,
            ),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = failureMessage(l10n, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final food = ref.watch(_planFoodProvider(widget.foodId));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: food.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(_planFoodProvider(widget.foodId)),
        ),
        data: (f) {
          _initAmount(f);
          return _form(context, l10n, f);
        },
      ),
    );
  }

  Widget _form(BuildContext context, AppLocalizations l10n, FoodDetail food) {
    final theme = Theme.of(context);
    final locale = context.localeName;
    final portions = food.portions;
    final byPortion = _byPortion == true && portions.isNotEmpty;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.entry == null ? l10n.planEditorNew : l10n.planEditorEdit,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(food.name, key: const Key('planEditorFood')),
          const SizedBox(height: 16),
          DropdownButtonFormField<MealType>(
            key: const Key('planEditorMeal'),
            initialValue: _meal,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.planMealField),
            items: [
              for (final m in MealType.values)
                DropdownMenuItem(
                  value: m,
                  child: Text(
                    mealLabel(l10n, m),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (m) => setState(() => _meal = m ?? _meal),
          ),
          const SizedBox(height: 16),
          if (portions.isNotEmpty) ...[
            SegmentedButton<bool>(
              key: const Key('planEditorMode'),
              segments: [
                ButtonSegment(value: true, label: Text(l10n.planAmountPortion)),
                ButtonSegment(value: false, label: Text(l10n.planAmountGrams)),
              ],
              selected: {byPortion},
              onSelectionChanged: (v) => setState(() {
                _byPortion = v.first;
                if (!v.first && _grams.text.isEmpty) {
                  final p = portions.firstWhere(
                    (p) => p.id == _portionId,
                    orElse: () => portions.first,
                  );
                  _grams.text = plainGrams(p.grams * _quantity);
                }
              }),
            ),
            const SizedBox(height: 16),
          ],
          if (byPortion) ...[
            DropdownButtonFormField<String>(
              key: const Key('planEditorPortion'),
              initialValue: _portionId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.planAmountPortion),
              items: [
                for (final p in portions)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.label} (${formatGrams(p.grams, locale)} g)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) => setState(() => _portionId = id),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.outlined(
                  key: const Key('planEditorQtyDecrease'),
                  tooltip: l10n.planQuantityDecrease,
                  onPressed: _quantity > PlanLimits.quantityStep
                      ? () =>
                            setState(() => _quantity -= PlanLimits.quantityStep)
                      : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: Text(
                    '× ${formatAmount(_quantity, locale, maxDecimals: 1)}',
                    key: const Key('planEditorQty'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton.outlined(
                  key: const Key('planEditorQtyIncrease'),
                  tooltip: l10n.planQuantityIncrease,
                  onPressed: _quantity < PlanLimits.quantityMax
                      ? () =>
                            setState(() => _quantity += PlanLimits.quantityStep)
                      : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ] else
            TextField(
              key: const Key('planEditorGrams'),
              controller: _grams,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.planGramsField,
                errorText: _gramsError,
                suffixText: 'g',
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                key: const Key('planEditorError'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('planEditorSave'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
