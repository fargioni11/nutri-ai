import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/diary_models.dart';

class WaterCard extends StatelessWidget {
  const WaterCard({super.key, required this.water, required this.onAdd});

  final WaterSummary water;
  final ValueChanged<int> onAdd;

  static const quickAmounts = [250, 500];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = context.nutritionColors;
    final locale = context.localeName;
    final target = water.targetMl;
    final ratio = target != null && target > 0 ? water.totalMl / target : 0.0;
    final total = formatAmount(water.totalMl, locale);
    final label = target == null
        ? l10n.waterTotal(total)
        : l10n.waterOf(total, formatAmount(target, locale));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_rounded, color: colors.water),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(l10n.water, style: theme.textTheme.titleMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              key: const Key('waterTotal'),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0).toDouble(),
                minHeight: 10,
                color: colors.water,
                backgroundColor: colors.track,
                semanticsLabel: label,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final amount in quickAmounts)
                  Semantics(
                    button: true,
                    label: l10n.addWaterSemantics('$amount'),
                    excludeSemantics: true,
                    child: FilledButton.tonal(
                      key: Key('addWater$amount'),
                      onPressed: () => onAdd(amount),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(96, 48),
                      ),
                      child: Text(l10n.addWaterAmount('$amount')),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
