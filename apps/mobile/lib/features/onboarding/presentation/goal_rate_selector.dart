import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/choice_tile.dart';
import '../../../core/widgets/common.dart';
import '../domain/profile_models.dart';

/// Goal choice plus the weekly rate options allowed for that goal.
class GoalRateSelector extends StatelessWidget {
  const GoalRateSelector({
    super.key,
    required this.goal,
    required this.rate,
    required this.onChanged,
  });

  final Goal? goal;
  final double rate;
  final void Function(Goal goal, double rate) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentGoal = goal;
    final options = currentGoal == null
        ? const <double>[]
        : weeklyRateOptionsFor(currentGoal);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in Goal.values)
          ChoiceTile(
            key: Key('goal_${g.name}'),
            title: goalLabel(l10n, g),
            selected: g == currentGoal,
            onTap: () {
              final allowed = weeklyRateOptionsFor(g);
              onChanged(g, allowed.contains(rate) ? rate : allowed.first);
            },
          ),
        if (currentGoal != null && options.length > 1) ...[
          const SizedBox(height: 8),
          SectionTitle(l10n.rateTitle),
          for (final option in options)
            ChoiceTile(
              key: Key('rate_$option'),
              title: option == 0
                  ? l10n.rateNone
                  : l10n.rateKg(
                      formatAmount(option, context.localeName, maxDecimals: 2),
                    ),
              selected: option == rate,
              onTap: () => onChanged(currentGoal, option),
            ),
          Text(l10n.rateHelp, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}
