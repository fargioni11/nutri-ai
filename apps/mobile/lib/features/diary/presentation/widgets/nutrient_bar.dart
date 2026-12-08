import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';

/// Horizontal progress bar for a macro (grams). `null` value ⇒ "—".
class NutrientBar extends StatelessWidget {
  const NutrientBar({
    super.key,
    required this.label,
    required this.value,
    required this.target,
    required this.color,
    this.incomplete = false,
  });

  final String label;
  final num? value;
  final num? target;
  final Color color;

  /// Some entries lack this nutrient: the total is a lower bound.
  final bool incomplete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = context.nutritionColors;
    final locale = context.localeName;
    final v = value;
    final t = target;
    final ratio = v != null && t != null && t > 0 ? v / t : 0.0;
    final valueText =
        formatGrams(v, locale) + (incomplete && v != null ? '*' : '');
    final text = t == null
        ? l10n.macroValueNoTarget(valueText)
        : l10n.macroValue(valueText, formatGrams(t, locale));
    return Semantics(
      container: true,
      label: l10n.macroSemantics(
        label,
        formatGrams(v, locale),
        formatGrams(t, locale),
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: colors.track),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: 0,
                        end: ratio.clamp(0.0, 1.0).toDouble(),
                      ),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, w, _) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: w,
                        child: ColoredBox(
                          color: ratio > 1 ? colors.exceeded : color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
