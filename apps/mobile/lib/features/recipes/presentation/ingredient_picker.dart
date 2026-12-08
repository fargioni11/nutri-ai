import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../foods/data/food_providers.dart';
import '../../foods/domain/food.dart';
import '../../foods/presentation/widgets/source_badge.dart';

/// Bottom sheet to search a catalog/own food. Recipes are excluded unless
/// [includeRecipes] (no nested recipes, ADR-0008). Resolves to the chosen food
/// or `null`.
Future<FoodSummary?> showIngredientPicker(
  BuildContext context, {
  bool includeRecipes = false,
}) => showModalBottomSheet<FoodSummary>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.9,
    child: IngredientPicker(includeRecipes: includeRecipes),
  ),
);

class IngredientPicker extends ConsumerStatefulWidget {
  const IngredientPicker({super.key, this.includeRecipes = false});

  final bool includeRecipes;

  static const debounce = Duration(milliseconds: 300);

  @override
  ConsumerState<IngredientPicker> createState() => _IngredientPickerState();
}

class _IngredientPickerState extends ConsumerState<IngredientPicker> {
  Timer? _debounce;
  List<FoodSummary> _items = const [];
  Object? _error;
  var _loading = false;
  String _query = '';
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(IngredientPicker.debounce, () => _search(value.trim()));
  }

  Future<void> _search(String query) async {
    final id = ++_requestId;
    if (query.length < 2) {
      setState(() {
        _query = query;
        _items = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _query = query;
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref.read(foodRepositoryProvider).search(query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _items = [
          for (final f in page.items)
            if (widget.includeRecipes || f.source.code != 'RECIPE') f,
        ];
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(l10n.ingredientPickerTitle),
              TextField(
                key: const Key('ingredientSearch'),
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (v) {
                  _debounce?.cancel();
                  _search(v.trim());
                },
                decoration: InputDecoration(
                  hintText: l10n.ingredientPickerHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? ErrorView(error: _error!, onRetry: () => _search(_query))
              : _query.length >= 2 && _items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.searchNoResults(_query),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (context, i) {
                    final food = _items[i];
                    return ListTile(
                      key: Key('ingredient_${food.id}'),
                      title: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(food.name),
                          if (food.source.isSynthetic) const DemoBadge(),
                        ],
                      ),
                      subtitle: Text(
                        l10n.kcalPer100g(
                          formatKcal(food.energyKcalPer100g, locale),
                        ),
                      ),
                      trailing: const Icon(Icons.add_rounded),
                      onTap: () => Navigator.of(context).pop(food),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
