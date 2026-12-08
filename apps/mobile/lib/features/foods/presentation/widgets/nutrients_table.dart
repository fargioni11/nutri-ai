import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/models/nutrients.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common.dart';

/// Nutrient rows; unknown values render as `—`, never as 0.
class NutrientsTable extends StatelessWidget {
  const NutrientsTable({
    super.key,
    required this.title,
    required this.nutrients,
    this.keyPrefix = 'nutrient',
  });

  final String title;
  final Nutrients nutrients;

  /// Distinguishes several tables on one screen (test keys).
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(title),
            for (final key in NutrientKey.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        nutrientLabel(l10n, key),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    Text(
                      nutrients[key] == null
                          ? unknownValue
                          : '${formatAmount(nutrients[key], locale, maxDecimals: 1)} ${nutrientUnit(key)}',
                      key: Key('${keyPrefix}_${key.name}'),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
