import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../weight/data/weight_providers.dart';
import '../../weight/domain/weight.dart';
import '../../weight/presentation/weight_providers.dart';
import '../data/health_gateway.dart';
import '../domain/weight_import.dart';

/// Opt-in, read-only weight import from Apple Health / Health Connect
/// (ADR-0016). Nothing is read until the person taps, nothing is saved
/// until they confirm, and imported values are marked as coming from Health.
class HealthImportScreen extends ConsumerStatefulWidget {
  const HealthImportScreen({super.key});

  @override
  ConsumerState<HealthImportScreen> createState() => _HealthImportScreenState();
}

class _HealthImportScreenState extends ConsumerState<HealthImportScreen> {
  late final Future<HealthAvailability> _availability = ref
      .read(healthGatewayProvider)
      .availability();
  WeightImportPlan? _plan;
  final _selected = <String>{};
  var _busy = false;

  Future<void> _read() async {
    final l10n = context.l10n;
    final gateway = ref.read(healthGatewayProvider);
    setState(() => _busy = true);
    try {
      final granted = await gateway.requestWeightRead();
      if (!granted && gateway.store == HealthStore.healthConnect) {
        if (mounted) showMessage(context, l10n.healthPermissionDenied);
        return;
      }
      final today = ref.read(todayProvider)();
      final from = dateOnly(addDays(today, -(healthImportDays - 1)));
      final samples = await gateway.readWeights(
        from,
        dateOnly(addDays(today, 1)),
      );
      final existing = await ref
          .read(weightRepositoryProvider)
          .list(from: toApiDate(from), to: toApiDate(today));
      final plan = planWeightImport(
        samples: samples,
        existing: existing,
        today: today,
      );
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _selected
          ..clear()
          ..addAll([
            for (final c in plan.candidates)
              if (c.selectedByDefault) c.date,
          ]);
      });
    } catch (e) {
      if (mounted) showMessage(context, l10n.healthReadError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final l10n = context.l10n;
    final plan = _plan;
    if (plan == null) return;
    final repo = ref.read(weightRepositoryProvider);
    setState(() => _busy = true);
    var imported = 0;
    final failed = <String>{};
    for (final c in plan.candidates.where((c) => _selected.contains(c.date))) {
      try {
        await repo.upsert(
          date: c.date,
          weightKg: c.kg,
          source: WeightSource.health,
        );
        imported++;
      } catch (_) {
        failed.add(c.date);
      }
    }
    ref.invalidate(recentWeightsProvider);
    if (!mounted) return;
    setState(() {
      _busy = false;
      // Imported days leave the list; failed ones stay selected for a retry.
      _plan = WeightImportPlan(
        candidates: [
          for (final c in plan.candidates)
            if (!_selected.contains(c.date) || failed.contains(c.date)) c,
        ],
        alreadyInApp: plan.alreadyInApp + imported,
        outOfRange: plan.outOfRange,
      );
      _selected
        ..clear()
        ..addAll(failed);
    });
    showMessage(
      context,
      failed.isEmpty
          ? l10n.healthImported(imported)
          : l10n.healthImportedPartial(imported, failed.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = ref.watch(healthGatewayProvider).store;
    final storeName = store == HealthStore.appleHealth
        ? l10n.healthStoreApple
        : l10n.healthStoreConnect;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthImportTitle)),
      body: FutureBuilder<HealthAvailability>(
        future: _availability,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final availability = snapshot.data ?? HealthAvailability.unsupported;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.healthImportIntro(storeName)),
              const SizedBox(height: 8),
              Text(
                l10n.healthImportPrivacy,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              ...switch (availability) {
                HealthAvailability.unsupported => [
                  InfoBanner(
                    key: const Key('healthUnsupported'),
                    icon: Icons.info_outline_rounded,
                    message: l10n.healthUnsupported,
                  ),
                ],
                HealthAvailability.needsInstall => [
                  InfoBanner(
                    icon: Icons.download_rounded,
                    message: l10n.healthNeedsInstall,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('healthInstall'),
                    onPressed: () => ref.read(healthGatewayProvider).install(),
                    child: Text(l10n.healthInstall),
                  ),
                ],
                HealthAvailability.available => _available(context, store),
              },
            ],
          );
        },
      ),
    );
  }

  List<Widget> _available(BuildContext context, HealthStore store) {
    final l10n = context.l10n;
    final locale = context.localeName;
    String kg(num v) =>
        l10n.weightKgValue(formatAmount(v, locale, maxDecimals: 2));
    final plan = _plan;
    return [
      OutlinedButton.icon(
        key: const Key('healthRead'),
        onPressed: _busy ? null : _read,
        icon: const Icon(Icons.monitor_weight_outlined),
        label: Text(l10n.healthRead(healthImportDays)),
      ),
      if (_busy) ...[
        const SizedBox(height: 16),
        const Center(child: CircularProgressIndicator()),
      ],
      if (plan != null) ...[
        const SizedBox(height: 16),
        if (plan.alreadyInApp > 0 || plan.outOfRange > 0)
          Text(
            [
              if (plan.alreadyInApp > 0)
                l10n.healthAlreadyInApp(plan.alreadyInApp),
              if (plan.outOfRange > 0) l10n.healthOutOfRange(plan.outOfRange),
            ].join(' '),
            key: const Key('healthSummary'),
          ),
        if (plan.candidates.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              store == HealthStore.appleHealth
                  ? l10n.healthNothingNewApple
                  : l10n.healthNothingNew,
              key: const Key('healthNothingNew'),
            ),
          )
        else ...[
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final c in plan.candidates)
                  CheckboxListTile(
                    key: Key('healthDay_${c.date}'),
                    value: _selected.contains(c.date),
                    onChanged: _busy
                        ? null
                        : (on) => setState(
                            () => on == true
                                ? _selected.add(c.date)
                                : _selected.remove(c.date),
                          ),
                    title: Text(
                      '${DateFormat.yMMMEd(locale).format(parseApiDate(c.date))} · ${kg(c.kg)}',
                    ),
                    subtitle: c.existingKg == null
                        ? null
                        : Text(l10n.healthReplaces(kg(c.existingKg!))),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('healthImport'),
            onPressed: _busy || _selected.isEmpty ? null : _import,
            child: Text(l10n.healthImportSelected(_selected.length)),
          ),
        ],
      ],
    ];
  }
}
