import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/widgets/common.dart';
import '../../foods/presentation/widgets/source_badge.dart';
import '../data/recipe_providers.dart';
import '../domain/recipe.dart';
import 'ingredient_picker.dart';

/// Create ([recipeId] null) or edit a recipe. All nutrition is computed by the
/// backend on save; the form only collects ingredients and amounts.
class RecipeEditorScreen extends ConsumerWidget {
  const RecipeEditorScreen({
    super.key,
    this.recipeId,
    required this.meal,
    required this.date,
  });

  final String? recipeId;
  final MealType meal;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = recipeId;
    if (id == null) return _RecipeForm(meal: meal, date: date);
    final l10n = context.l10n;
    return ref
        .watch(recipeDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(l10n.recipeEditTitle)),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: Text(l10n.recipeEditTitle)),
            body: ErrorView(
              error: e,
              onRetry: () => ref.invalidate(recipeDetailProvider(id)),
            ),
          ),
          data: (r) => _RecipeForm(initial: r, meal: meal, date: date),
        );
  }
}

class _IngredientRow {
  _IngredientRow({
    required this.foodId,
    required this.name,
    required this.isSynthetic,
    required num grams,
  }) : grams = TextEditingController(text: _plain(grams));

  final String foodId;
  final String name;
  final bool isSynthetic;
  final TextEditingController grams;

  static String _plain(num v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

num? _parse(String text) {
  final t = text.trim().replaceAll(',', '.');
  return t.isEmpty ? null : num.tryParse(t);
}

class _RecipeForm extends ConsumerStatefulWidget {
  const _RecipeForm({this.initial, required this.meal, required this.date});

  final RecipeDetail? initial;
  final MealType meal;
  final String date;

  @override
  ConsumerState<_RecipeForm> createState() => _RecipeFormState();
}

class _RecipeFormState extends ConsumerState<_RecipeForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _cooked;
  late int _servings;
  late final List<_IngredientRow> _ingredients;
  var _saving = false;
  var _dirty = false;
  var _showIngredientsError = false;

  @override
  void initState() {
    super.initState();
    final r = widget.initial;
    _name = TextEditingController(text: r?.name ?? '');
    _cooked = TextEditingController(
      text: r?.cookedWeightG == null
          ? ''
          : _IngredientRow._plain(r!.cookedWeightG!),
    );
    _servings = r?.servings ?? 1;
    _ingredients = [
      for (final i in r?.ingredients ?? const <RecipeIngredient>[])
        _IngredientRow(
          foodId: i.foodId,
          name: i.name,
          isSynthetic: i.source.isSynthetic,
          grams: i.grams,
        ),
    ];
  }

  @override
  void dispose() {
    _name.dispose();
    _cooked.dispose();
    for (final i in _ingredients) {
      i.grams.dispose();
    }
    super.dispose();
  }

  void _touch() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _addIngredient() async {
    if (_ingredients.length >= RecipeLimits.maxIngredients) return;
    final food = await showIngredientPicker(context);
    if (food == null || !mounted) return;
    setState(() {
      _dirty = true;
      _showIngredientsError = false;
      _ingredients.add(
        _IngredientRow(
          foodId: food.id,
          name: food.name,
          isSynthetic: food.source.isSynthetic,
          grams: food.defaultPortion?.grams ?? 100,
        ),
      );
    });
  }

  void _remove(int index) => setState(() {
    _dirty = true;
    _ingredients.removeAt(index).grams.dispose();
  });

  String? _gramsValidator(String? v) {
    final n = _parse(v ?? '');
    return n == null ||
            n < RecipeLimits.minIngredientGrams ||
            n > RecipeLimits.maxIngredientGrams
        ? context.l10n.recipeGramsInvalid
        : null;
  }

  String? _cookedValidator(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    final n = _parse(v!);
    return n == null || n < 1 || n > RecipeLimits.maxWeightG
        ? context.l10n.recipeWeightInvalid
        : null;
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _showIngredientsError = _ingredients.isEmpty);
    if (_saving || !formOk || _ingredients.isEmpty) return;
    final l10n = context.l10n;
    final input = RecipeInput(
      name: _name.text.trim(),
      servings: _servings,
      cookedWeightG: _parse(_cooked.text),
      ingredients: [
        for (final i in _ingredients)
          RecipeIngredientInput(foodId: i.foodId, grams: _parse(i.grams.text)!),
      ],
    );
    setState(() => _saving = true);
    final repo = ref.read(recipeRepositoryProvider);
    final editing = widget.initial;
    try {
      final saved = editing == null
          ? await repo.create(input)
          : await repo.update(editing.id, input);
      ref.invalidate(recipesProvider);
      ref.invalidate(recipeDetailProvider(saved.id));
      if (!mounted) return;
      _dirty = false;
      showMessage(context, l10n.recipeSaved);
      if (editing == null) {
        context.pushReplacement(
          '/recipes/${saved.id}?meal=${widget.meal.name}&date=${widget.date}',
        );
      } else {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, failureMessage(l10n, e));
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _confirmDiscard() async {
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.recipeDiscardTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('recipeDiscardConfirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.recipeDiscard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _dirty = false);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final numberInput = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    const numberKeyboard = TextInputType.numberWithOptions(decimal: true);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initial == null ? l10n.recipeNewTitle : l10n.recipeEditTitle,
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
              children: [
                TextFormField(
                  key: const Key('recipeName'),
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 120,
                  onChanged: (_) => _touch(),
                  decoration: InputDecoration(labelText: l10n.recipeNameLabel),
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 2 ? l10n.requiredField : null,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.recipeServingsLabel,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    IconButton.outlined(
                      key: const Key('servingsDecrease'),
                      tooltip: l10n.recipeServingsDecrease,
                      onPressed: _servings > 1
                          ? () => setState(() {
                              _dirty = true;
                              _servings--;
                            })
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '$_servings',
                        key: const Key('servingsValue'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton.outlined(
                      key: const Key('servingsIncrease'),
                      tooltip: l10n.recipeServingsIncrease,
                      onPressed: _servings < RecipeLimits.maxServings
                          ? () => setState(() {
                              _dirty = true;
                              _servings++;
                            })
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('recipeCookedWeight'),
                  controller: _cooked,
                  keyboardType: numberKeyboard,
                  inputFormatters: numberInput,
                  onChanged: (_) => _touch(),
                  validator: _cookedValidator,
                  decoration: InputDecoration(
                    labelText: l10n.recipeCookedWeightLabel,
                    helperText: l10n.recipeCookedWeightHelp,
                    helperMaxLines: 3,
                    suffixText: 'g',
                  ),
                ),
                const SizedBox(height: 16),
                SectionTitle(l10n.recipeIngredientsSection),
                if (_ingredients.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.recipeIngredientsEmpty,
                      key: const Key('recipeIngredientsEmpty'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: _showIngredientsError
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (var i = 0; i < _ingredients.length; i++)
                  Padding(
                    key: ObjectKey(_ingredients[i]),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _ingredients[i].name,
                                  style: theme.textTheme.bodyLarge,
                                ),
                                if (_ingredients[i].isSynthetic)
                                  const DemoBadge(),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 104,
                          child: TextFormField(
                            key: Key('ingredientGrams_$i'),
                            controller: _ingredients[i].grams,
                            keyboardType: numberKeyboard,
                            inputFormatters: numberInput,
                            onChanged: (_) => _touch(),
                            validator: _gramsValidator,
                            decoration: InputDecoration(
                              labelText: l10n.recipeIngredientGrams,
                              suffixText: 'g',
                              errorMaxLines: 2,
                            ),
                          ),
                        ),
                        IconButton(
                          key: Key('ingredientRemove_$i'),
                          tooltip: l10n.recipeRemoveIngredient(
                            _ingredients[i].name,
                          ),
                          onPressed: () => _remove(i),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('recipeAddIngredient'),
                  onPressed: _ingredients.length >= RecipeLimits.maxIngredients
                      ? null
                      : _addIngredient,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.recipeAddIngredient),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.recipeCalcNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              key: const Key('recipeSave'),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(l10n.recipeSave),
            ),
          ),
        ),
      ),
    );
  }
}
