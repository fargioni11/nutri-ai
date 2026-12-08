import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/widgets/common.dart';
import '../../foods/presentation/food_providers.dart';
import '../../foods/presentation/widgets/amount_selector.dart';
import '../domain/diary_models.dart';
import 'diary_providers.dart';

Future<void> showEditEntrySheet(BuildContext context, DiaryEntry entry) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => EditEntrySheet(entry: entry),
    );

class EditEntrySheet extends ConsumerStatefulWidget {
  const EditEntrySheet({super.key, required this.entry});

  final DiaryEntry entry;

  @override
  ConsumerState<EditEntrySheet> createState() => _EditEntrySheetState();
}

class _EditEntrySheetState extends ConsumerState<EditEntrySheet> {
  late MealType _meal = widget.entry.mealType;
  EntryAmount? _amount;
  var _amountInvalid = false;
  var _saving = false;
  String? _error;

  EntryAmount get _initialAmount {
    final portion = widget.entry.portion;
    final quantity = widget.entry.quantity;
    return portion != null && quantity != null
        ? PortionAmount(portionId: portion.id, quantity: quantity)
        : GramsAmount(widget.entry.grams);
  }

  Future<void> _save() async {
    final amount = _amount ?? _initialAmount;
    setState(() {
      _saving = true;
      _error = null;
    });
    final l10n = context.l10n;
    try {
      await ref
          .read(diaryActionsProvider)
          .updateEntry(
            widget.entry,
            DiaryEntryPatch(
              mealType: _meal == widget.entry.mealType ? null : _meal,
              amount: amount,
            ),
          );
      if (mounted) Navigator.of(context).pop();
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
    final food = ref.watch(foodDetailProvider(widget.entry.food.id));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.editEntryTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(widget.entry.food.name),
            const SizedBox(height: 16),
            switch (food) {
              AsyncValue(:final value?) => AmountSelector(
                portions: value.portions,
                initial: _initialAmount,
                onChanged: (a) => setState(() {
                  _amount = a;
                  _amountInvalid = a == null;
                }),
              ),
              AsyncValue(:final error?) => ErrorView(
                error: error,
                onRetry: () =>
                    ref.invalidate(foodDetailProvider(widget.entry.food.id)),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
            const SizedBox(height: 16),
            MealSelector(
              value: _meal,
              onChanged: (m) => setState(() => _meal = m),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveEntry'),
              onPressed: _saving || _amountInvalid || !food.hasValue
                  ? null
                  : _save,
              child: Text(l10n.saveChanges),
            ),
          ],
        ),
      ),
    );
  }
}
