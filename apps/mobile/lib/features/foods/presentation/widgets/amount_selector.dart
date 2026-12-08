import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/formatters.dart';
import '../../../diary/domain/diary_models.dart';
import '../../../../core/models/meal_type.dart';
import '../../domain/food.dart';

/// Lets the user pick a portion + quantity, or raw grams.
/// Emits `null` while the input is invalid.
class AmountSelector extends StatefulWidget {
  const AmountSelector({
    super.key,
    required this.portions,
    required this.onChanged,
    this.initial,
  });

  final List<Portion> portions;
  final EntryAmount? initial;
  final ValueChanged<EntryAmount?> onChanged;

  /// Initial amount when none is given: default portion ×1, else 100 g.
  static EntryAmount defaultFor(List<Portion> portions, Portion? preferred) {
    final portion = preferred ?? (portions.isEmpty ? null : portions.first);
    return portion == null
        ? const GramsAmount(100)
        : PortionAmount(portionId: portion.id, quantity: 1);
  }

  @override
  State<AmountSelector> createState() => _AmountSelectorState();
}

class _AmountSelectorState extends State<AmountSelector> {
  static const _quantityStep = 0.5;
  static const _gramsStep = 10;

  String? _portionId;
  num _quantity = 1;
  late final TextEditingController _grams;

  @override
  void initState() {
    super.initState();
    final initial =
        widget.initial ?? AmountSelector.defaultFor(widget.portions, null);
    switch (initial) {
      case PortionAmount(:final portionId, :final quantity)
          when widget.portions.any((p) => p.id == portionId):
        _portionId = portionId;
        _quantity = quantity;
        _grams = TextEditingController(text: '100');
      case GramsAmount(:final grams):
        _grams = TextEditingController(text: _fmt(grams));
      case PortionAmount():
        _grams = TextEditingController(text: '100');
    }
  }

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  static String _fmt(num value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  num? get _parsedGrams {
    final v = num.tryParse(_grams.text.trim().replaceAll(',', '.'));
    return v != null && v > 0 ? v : null;
  }

  void _emit() {
    final portionId = _portionId;
    if (portionId != null) {
      widget.onChanged(
        PortionAmount(portionId: portionId, quantity: _quantity),
      );
    } else {
      final g = _parsedGrams;
      widget.onChanged(g == null ? null : GramsAmount(g));
    }
  }

  void _selectPortion(String? id) {
    setState(() => _portionId = id);
    _emit();
  }

  void _changeQuantity(int direction) {
    setState(() {
      final next = _quantity + direction * _quantityStep;
      _quantity = next < _quantityStep ? _quantityStep : next;
    });
    _emit();
  }

  void _changeGrams(int direction) {
    final current = _parsedGrams ?? 0;
    final next = current + direction * _gramsStep;
    _grams.text = _fmt(next < 1 ? 1 : next);
    _emit();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    final byPortion = _portionId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.portionLabel, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in widget.portions)
              ChoiceChip(
                key: Key('portion_${p.id}'),
                label: Text('${p.label} (${formatGrams(p.grams, locale)} g)'),
                selected: _portionId == p.id,
                onSelected: (_) => _selectPortion(p.id),
              ),
            ChoiceChip(
              key: const Key('portion_grams'),
              label: Text(l10n.gramsOption),
              selected: !byPortion,
              onSelected: (_) => _selectPortion(null),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          byPortion ? l10n.quantityLabel : l10n.gramsLabel,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.filledTonal(
              key: const Key('amountDecrease'),
              tooltip: l10n.decrease,
              onPressed: () =>
                  byPortion ? _changeQuantity(-1) : _changeGrams(-1),
              icon: const Icon(Icons.remove_rounded),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: byPortion
                  ? Text(
                      formatAmount(_quantity, locale, maxDecimals: 2),
                      key: const Key('quantityValue'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    )
                  : TextFormField(
                      key: const Key('gramsField'),
                      controller: _grams,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: InputDecoration(
                        suffixText: 'g',
                        errorText: _parsedGrams == null
                            ? l10n.gramsInvalid
                            : null,
                      ),
                      onChanged: (_) {
                        setState(() {});
                        _emit();
                      },
                    ),
            ),
            const SizedBox(width: 12),
            IconButton.filledTonal(
              key: const Key('amountIncrease'),
              tooltip: l10n.increase,
              onPressed: () => byPortion ? _changeQuantity(1) : _changeGrams(1),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

/// Meal picker as wrap-able chips (safe at large text sizes).
class MealSelector extends StatelessWidget {
  const MealSelector({super.key, required this.value, required this.onChanged});

  final MealType value;
  final ValueChanged<MealType> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.mealLabel, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final meal in MealType.values)
              ChoiceChip(
                key: Key('meal_${meal.name}'),
                label: Text(mealLabel(l10n, meal)),
                selected: meal == value,
                onSelected: (_) => onChanged(meal),
              ),
          ],
        ),
      ],
    );
  }
}
