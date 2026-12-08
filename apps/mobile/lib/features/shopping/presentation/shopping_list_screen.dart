import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../data/shopping_providers.dart';
import '../domain/shopping_item.dart';
import 'from_recipes_sheet.dart';

/// Parses an optional grams field: empty ⇒ null (amount not set).
/// Returns `(ok: false)` when the text is not a valid amount.
({bool ok, num? grams}) parseShoppingGrams(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return (ok: true, grams: null);
  final value = num.tryParse(t);
  if (value == null || value < 0.01 || value > ShoppingLimits.gramsMax) {
    return (ok: false, grams: null);
  }
  return (ok: true, grams: value);
}

/// Offline-first shopping list. Changes apply locally at once and sync in
/// the background; the server copy is shown once nothing is pending.
class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  final _addController = TextEditingController();
  String? _addError;
  var _offline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _sync() async {
    try {
      final result = await ref.read(shoppingActionsProvider).sync();
      if (!mounted) return;
      setState(() => _offline = result.status == ShoppingSyncStatus.offline);
      if (result.dropped > 0) {
        showMessage(context, context.l10n.shoppingDropped);
      }
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(context.l10n, e));
    }
  }

  Future<void> _add() async {
    final l10n = context.l10n;
    final label = _addController.text.trim();
    if (label.isEmpty) {
      setState(() => _addError = l10n.shoppingLabelRequired);
      return;
    }
    setState(() => _addError = null);
    _addController.clear();
    await ref.read(shoppingActionsProvider).add(label);
  }

  Future<void> _remove(ShoppingItem item) async {
    final l10n = context.l10n;
    final actions = ref.read(shoppingActionsProvider);
    await actions.remove([item]);
    if (!mounted) return;
    showMessage(
      context,
      l10n.shoppingItemRemoved,
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () => actions.restore(item),
      ),
    );
  }

  Future<void> _clearChecked(List<ShoppingItem> checked) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.shoppingClearCheckedConfirm(checked.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('shoppingClearCheckedConfirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.shoppingRemove),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(shoppingActionsProvider).remove(checked);
  }

  Future<void> _edit(ShoppingItem item) async {
    final result = await showDialog<({String label, num? grams})>(
      context: context,
      builder: (_) => _EditItemDialog(item: item),
    );
    if (result == null) return;
    await ref
        .read(shoppingActionsProvider)
        .edit(item, label: result.label, grams: result.grams);
  }

  Future<void> _fromRecipes() async {
    final added = await showFromRecipesSheet(context);
    if (added == true && mounted) {
      setState(() => _offline = false);
      showMessage(context, context.l10n.shoppingFromRecipesDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(shoppingSyncCoordinatorProvider);
    final l10n = context.l10n;
    final items = ref.watch(shoppingItemsProvider);
    final pending = ref.watch(shoppingPendingCountProvider).value ?? 0;
    final list = items.value;
    final checked = list?.where((i) => i.checked).toList() ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingTitle),
        actions: [
          IconButton(
            key: const Key('shoppingFromRecipes'),
            tooltip: l10n.shoppingFromRecipes,
            onPressed: _fromRecipes,
            icon: const Icon(Icons.playlist_add_rounded),
          ),
          IconButton(
            key: const Key('shoppingClearChecked'),
            tooltip: l10n.shoppingClearChecked,
            onPressed: checked.isEmpty ? null : () => _clearChecked(checked),
            icon: const Icon(Icons.remove_done_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _sync,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (_offline || pending > 0) ...[
                InfoBanner(
                  key: const Key('shoppingStatus'),
                  icon: Icons.cloud_off_rounded,
                  message: [
                    if (_offline)
                      list == null ? l10n.shoppingNoData : l10n.shoppingOffline,
                    if (pending > 0) l10n.shoppingPending(pending),
                  ].join(' '),
                ),
                const SizedBox(height: 12),
              ],
              _AddField(
                controller: _addController,
                error: _addError,
                onSubmit: _add,
              ),
              const SizedBox(height: 8),
              ...switch (items) {
                AsyncValue(:final error?) when list == null => [
                  ErrorView(error: error, onRetry: _sync),
                ],
                _ when list == null => [
                  if (!_offline)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
                _ when list.isEmpty => [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      l10n.shoppingEmpty,
                      key: const Key('shoppingEmpty'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
                _ => _sections(list),
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(List<ShoppingItem> list) {
    final l10n = context.l10n;
    final toBuy = list.where((i) => !i.checked).toList();
    final bought = list.where((i) => i.checked).toList();
    Widget row(ShoppingItem item) => _ItemRow(
      key: ValueKey(item.id),
      item: item,
      onChanged: (v) => ref.read(shoppingActionsProvider).setChecked(item, v),
      onEdit: () => _edit(item),
      onRemove: () => _remove(item),
    );
    return [
      if (toBuy.isNotEmpty) ...[
        SectionTitle(l10n.shoppingPendingSection),
        ...toBuy.map(row),
      ],
      if (bought.isNotEmpty) ...[
        const SizedBox(height: 8),
        SectionTitle(l10n.shoppingCheckedSection),
        ...bought.map(row),
      ],
    ];
  }
}

class _AddField extends StatelessWidget {
  const _AddField({
    required this.controller,
    required this.error,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextField(
      key: const Key('shoppingAddField'),
      controller: controller,
      maxLength: ShoppingLimits.labelMax,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmit(),
      decoration: InputDecoration(
        labelText: l10n.shoppingAddLabel,
        errorText: error,
        counterText: '',
        suffixIcon: IconButton(
          key: const Key('shoppingAddSubmit'),
          tooltip: l10n.shoppingAdd,
          onPressed: onSubmit,
          icon: const Icon(Icons.add_rounded),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.item,
    required this.onChanged,
    required this.onEdit,
    required this.onRemove,
  });

  final ShoppingItem item;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final grams = item.grams;
    return Dismissible(
      key: ValueKey('dismiss_${item.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: theme.colorScheme.errorContainer,
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
          semanticLabel: l10n.shoppingRemove,
        ),
      ),
      child: CheckboxListTile(
        key: Key('shoppingItem_${item.id}'),
        contentPadding: const EdgeInsets.only(left: 4),
        controlAffinity: ListTileControlAffinity.leading,
        value: item.checked,
        onChanged: (v) => onChanged(v ?? false),
        title: Text(
          item.label,
          style: item.checked
              ? TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : null,
        ),
        subtitle: grams == null
            ? null
            : Text(
                l10n.shoppingGramsValue(formatGrams(grams, context.localeName)),
              ),
        secondary: IconButton(
          key: Key('shoppingEdit_${item.id}'),
          tooltip: l10n.shoppingEditTitle,
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
      ),
    );
  }
}

class _EditItemDialog extends StatefulWidget {
  const _EditItemDialog({required this.item});

  final ShoppingItem item;

  @override
  State<_EditItemDialog> createState() => _EditItemDialogState();
}

class _EditItemDialogState extends State<_EditItemDialog> {
  late final _label = TextEditingController(text: widget.item.label);
  late final _grams = TextEditingController(
    text: widget.item.grams == null ? '' : '${widget.item.grams}',
  );
  String? _labelError;
  String? _gramsError;

  @override
  void dispose() {
    _label.dispose();
    _grams.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = context.l10n;
    final label = _label.text.trim();
    final grams = parseShoppingGrams(_grams.text);
    setState(() {
      _labelError = label.isEmpty ? l10n.shoppingLabelRequired : null;
      _gramsError = grams.ok ? null : l10n.shoppingGramsInvalid;
    });
    if (label.isEmpty || !grams.ok) return;
    Navigator.of(context).pop((label: label, grams: grams.grams));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.shoppingEditTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('shoppingEditLabel'),
            controller: _label,
            maxLength: ShoppingLimits.labelMax,
            decoration: InputDecoration(
              labelText: l10n.shoppingLabelField,
              errorText: _labelError,
            ),
          ),
          TextField(
            key: const Key('shoppingEditGrams'),
            controller: _grams,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.shoppingGramsField,
              errorText: _gramsError,
              suffixText: 'g',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('shoppingEditSave'),
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
