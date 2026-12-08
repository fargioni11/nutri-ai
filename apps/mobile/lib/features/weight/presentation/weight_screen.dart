import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../diary/presentation/diary_providers.dart';
import '../data/weight_providers.dart';
import '../domain/weight.dart';
import 'weight_chart.dart';
import 'weight_providers.dart';

class WeightScreen extends ConsumerStatefulWidget {
  const WeightScreen({super.key});

  @override
  ConsumerState<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends ConsumerState<WeightScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weight = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  num? get _parsed => num.tryParse(_weight.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final l10n = context.l10n;
    try {
      await ref
          .read(weightRepositoryProvider)
          .upsert(
            date: toApiDate(ref.read(todayProvider)()),
            weightKg: _parsed!,
          );
      ref.invalidate(recentWeightsProvider);
      confirmHaptic(ref);
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      _weight.clear();
      showMessage(context, l10n.weightSaved);
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    final weights = ref.watch(recentWeightsProvider);
    final today = ref.watch(todayProvider)();
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weightTitle),
        actions: [
          IconButton(
            key: const Key('openHealthImport'),
            tooltip: l10n.healthImportTitle,
            icon: const Icon(Icons.health_and_safety_outlined),
            onPressed: () => context.push('/health-import'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          try {
            ref.invalidate(recentWeightsProvider);
            await ref.read(recentWeightsProvider.future);
          } on Exception {
            // Rendered by the provider error state.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(l10n.logTodayWeight),
                      TextFormField(
                        key: const Key('weightInput'),
                        controller: _weight,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.weightLabel,
                          suffixText: 'kg',
                        ),
                        validator: (_) {
                          final v = _parsed;
                          return v == null || v < 35 || v > 300
                              ? l10n.weightRange
                              : null;
                        },
                        onFieldSubmitted: (_) => _save(),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('saveWeight'),
                        onPressed: _saving ? null : _save,
                        child: Text(l10n.save),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            switch (weights) {
              AsyncValue(:final value?) when value.isEmpty => Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.weightEmpty, style: theme.textTheme.bodyLarge),
              ),
              AsyncValue(:final value?) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionTitle(l10n.weightChartTitle),
                          WeightChart(
                            entries: value,
                            from: addDays(today, -(weightWindowDays - 1)),
                            to: today,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.weightNote,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionTitle(l10n.recentWeights),
                  Card(
                    child: Column(
                      children: [
                        for (final e in value.reversed.take(10))
                          ListTile(
                            title: Text(
                              DateFormat.yMMMEd(locale)
                                  .format(parseApiDate(e.date)),
                            ),
                            subtitle: e.source == WeightSource.health
                                ? Text(l10n.weightFromHealth)
                                : null,
                            trailing: Text(
                              l10n.weightKgValue(
                                formatAmount(
                                  e.weightKg,
                                  locale,
                                  maxDecimals: 1,
                                ),
                              ),
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              AsyncValue(:final error?) => SizedBox(
                height: 320,
                child: ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(recentWeightsProvider),
                ),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(16),
                child: SkeletonBox(height: 200, radius: 24),
              ),
            },
          ],
        ),
      ),
    );
  }
}
