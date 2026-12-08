import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../data/food_providers.dart';
import '../domain/food.dart';
import 'widgets/source_badge.dart';

class FoodSearchScreen extends ConsumerStatefulWidget {
  const FoodSearchScreen({super.key, required this.meal, required this.date});

  final MealType meal;
  final String date;

  static const debounce = Duration(milliseconds: 350);
  static const minQueryLength = 2;

  @override
  ConsumerState<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends ConsumerState<FoodSearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<FoodSummary> _items = const [];
  String? _nextCursor;
  Object? _error;
  var _loading = false;
  var _loadingMore = false;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(FoodSearchScreen.debounce, () => _search(value.trim()));
    setState(() {});
  }

  Future<void> _search(String query) async {
    final id = ++_requestId;
    if (query.length < FoodSearchScreen.minQueryLength) {
      setState(() {
        _query = query;
        _items = const [];
        _nextCursor = null;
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
        _items = page.items;
        _nextCursor = page.nextCursor;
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

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    if (cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(foodRepositoryProvider)
          .search(_query, cursor: cursor);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...page.items];
        _nextCursor = page.nextCursor;
      });
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  String get _queryParams => 'meal=${widget.meal.name}&date=${widget.date}';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.searchTitle),
        actions: [
          IconButton(
            key: const Key('openRecipes'),
            tooltip: l10n.recipesOpen,
            icon: const Icon(Icons.menu_book_rounded),
            onPressed: () => context.push('/recipes?$_queryParams'),
          ),
          IconButton(
            key: const Key('openBarcode'),
            tooltip: l10n.barcodeOpen,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => context.push('/barcode?$_queryParams'),
          ),
          IconButton(
            key: const Key('openAiLog'),
            tooltip: l10n.aiLogOpen,
            icon: const Icon(Icons.auto_awesome_rounded),
            onPressed: () => context.push('/ai/log?$_queryParams'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                key: const Key('searchField'),
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (v) {
                  _debounce?.cancel();
                  _search(v.trim());
                },
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.clearSearch,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _controller.clear();
                            _onChanged('');
                          },
                        ),
                ),
              ),
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('createCustomFood'),
        onPressed: () => context.push('/foods/new?$_queryParams'),
        icon: const Icon(Icons.edit_note_rounded),
        label: Text(l10n.createCustomFood),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorView(error: _error!, onRetry: () => _search(_query));
    }
    if (_query.length < FoodSearchScreen.minQueryLength) {
      return _Hint(text: l10n.searchPrompt);
    }
    if (_items.isEmpty) {
      return _Hint(text: l10n.searchNoResults(_query));
    }
    final locale = context.localeName;
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: _items.length + (_nextCursor != null ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
      itemBuilder: (context, index) {
        if (index == _items.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: _loadingMore ? null : _loadMore,
              child: Text(l10n.loadMore),
            ),
          );
        }
        final food = _items[index];
        return ListTile(
          key: Key('food_${food.id}'),
          minVerticalPadding: 12,
          title: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(food.name, style: theme.textTheme.titleMedium),
              if (food.source.isSynthetic) const DemoBadge(),
            ],
          ),
          subtitle: Text(
            [
              if (food.brand != null && food.brand!.isNotEmpty) food.brand!,
              l10n.kcalPer100g(formatKcal(food.energyKcalPer100g, locale)),
            ].join(' · '),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push('/foods/${food.id}?$_queryParams'),
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}
