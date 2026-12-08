import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/common.dart';
import '../data/habits_providers.dart';
import '../domain/habits.dart';
import 'habit_texts.dart';

Future<void> showHabitsChooser(BuildContext context, List<Habit> habits) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => HabitsChooser(habits: habits),
    );

/// Turn catalog habits on/off and set days per week; each change is saved.
class HabitsChooser extends ConsumerStatefulWidget {
  const HabitsChooser({super.key, required this.habits});

  final List<Habit> habits;

  @override
  ConsumerState<HabitsChooser> createState() => _HabitsChooserState();
}

class _HabitsChooserState extends ConsumerState<HabitsChooser> {
  late final _active = {for (final h in widget.habits) h.kind: h.active};
  late final _target = {for (final h in widget.habits) h.kind: h.targetDays};
  final _busy = <HabitKind>{};

  Future<void> _save(HabitKind kind, {bool? active, int? targetDays}) async {
    final prevActive = _active[kind]!;
    final prevTarget = _target[kind]!;
    setState(() {
      _busy.add(kind);
      _active[kind] = active ?? prevActive;
      _target[kind] = targetDays ?? prevTarget;
    });
    try {
      await ref
          .read(habitsRepositoryProvider)
          .configure(kind, active: _active[kind]!, targetDays: _target[kind]!);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _active[kind] = prevActive;
        _target[kind] = prevTarget;
      });
      showMessage(context, failureMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy.remove(kind));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.habitsChoose, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final h in widget.habits) ...[
            SwitchListTile(
              key: Key('habitSwitch_${h.kind.name}'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(habitIcon(h.kind)),
              title: Text(habitTitle(l10n, h.kind)),
              subtitle: Text(
                h.available ? habitHint(l10n, h.kind) : l10n.habitUnavailable,
              ),
              value: _active[h.kind]!,
              onChanged: !h.available || _busy.contains(h.kind)
                  ? null
                  : (v) => _save(h.kind, active: v),
            ),
            if (_active[h.kind]!)
              Row(
                children: [
                  const SizedBox(width: 40),
                  IconButton(
                    key: Key('habitTargetDecrease_${h.kind.name}'),
                    tooltip: l10n.habitTargetDecrease,
                    onPressed: _target[h.kind]! > 1 && !_busy.contains(h.kind)
                        ? () => _save(h.kind, targetDays: _target[h.kind]! - 1)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Expanded(
                    child: Text(
                      l10n.habitTargetDays(_target[h.kind]!),
                      key: Key('habitTarget_${h.kind.name}'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    key: Key('habitTargetIncrease_${h.kind.name}'),
                    tooltip: l10n.habitTargetIncrease,
                    onPressed: _target[h.kind]! < 7 && !_busy.contains(h.kind)
                        ? () => _save(h.kind, targetDays: _target[h.kind]! + 1)
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            const Divider(),
          ],
        ],
      ),
    );
  }
}
