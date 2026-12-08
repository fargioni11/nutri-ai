import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../domain/profile_models.dart';

class OnboardingResultView extends StatefulWidget {
  const OnboardingResultView({
    super.key,
    required this.result,
    required this.onStart,
  });

  final ProfileResult result;
  final Future<void> Function() onStart;

  @override
  State<OnboardingResultView> createState() => _OnboardingResultViewState();
}

class _OnboardingResultViewState extends State<OnboardingResultView> {
  var _starting = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = context.nutritionColors;
    final locale = context.localeName;
    final targets = widget.result.targets;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resultTitle),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(l10n.resultSubtitle, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            if (targets != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.energy, style: theme.textTheme.titleMedium),
                      Text(
                        l10n.kcalValue(formatKcal(targets.energyKcal, locale)),
                        key: const Key('targetEnergy'),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: colors.energy,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TargetChip(
                            label: l10n.protein,
                            value: '${formatGrams(targets.proteinG, locale)} g',
                            color: colors.protein,
                          ),
                          _TargetChip(
                            label: l10n.carbs,
                            value: '${formatGrams(targets.carbsG, locale)} g',
                            color: colors.carbs,
                          ),
                          _TargetChip(
                            label: l10n.fat,
                            value: '${formatGrams(targets.fatG, locale)} g',
                            color: colors.fat,
                          ),
                          _TargetChip(
                            label: l10n.fiber,
                            value: '${formatGrams(targets.fiberG, locale)} g',
                            color: colors.fiber,
                          ),
                          _TargetChip(
                            label: l10n.water,
                            value:
                                '${formatAmount(targets.waterMl, locale)} ml',
                            color: colors.water,
                          ),
                        ],
                      ),
                      if (targets.minimumApplied) ...[
                        const SizedBox(height: 12),
                        Text(
                          l10n.minimumAppliedNote,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            for (final code in widget.result.warnings) ...[
              const SizedBox(height: 12),
              InfoBanner(
                icon: Icons.info_outline_rounded,
                message: warningText(l10n, code),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              l10n.wellnessDisclaimer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('onboardingStart'),
              onPressed: _starting
                  ? null
                  : () async {
                      setState(() => _starting = true);
                      await widget.onStart();
                      if (mounted) setState(() => _starting = false);
                    },
              child: Text(l10n.start),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetChip extends StatelessWidget {
  const _TargetChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text('$label · $value', style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
