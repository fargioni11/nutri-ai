import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../diary/presentation/diary_providers.dart';
import '../data/habits_providers.dart';
import '../domain/habits.dart';
import 'habit_texts.dart';
import 'habits_chooser.dart';

/// Days back a manual check-in can still be changed (mirrors the API).
const checkinPastDays = 31;

/// "Hábitos sin culpa": weekly flexible goals, no streaks, no failure states.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  final _saving = <String>{};

  Future<void> _choose(String from) async {
    final week = ref.read(habitWeekProvider(from)).value;
    if (week == null) return;
    await showHabitsChooser(context, week.habits);
    ref.invalidate(habitWeekProvider(from));
  }

  Future<void> _toggle(String from, Habit habit, HabitDay day) async {
    final key = '${habit.kind.name}-${day.date}';
    if (_saving.contains(key)) return;
    setState(() => _saving.add(key));
    try {
      await ref
          .read(habitsRepositoryProvider)
          .setCheckin(
            habit.kind,
            day.date,
            done: day.status != HabitDayStatus.done,
          );
      confirmHaptic(ref);
      ref.invalidate(habitWeekProvider(from));
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _saving.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final from = ref.watch(selectedHabitWeekProvider);
    final weekNav = ref.read(selectedHabitWeekProvider.notifier);
    final today = toApiDate(ref.watch(todayProvider)());
    final isCurrent = from == toApiDate(startOfWeek(parseApiDate(today)));
    final week = ref.watch(habitWeekProvider(from));
    final fmt = DateFormat.MMMd(locale);
    final range = l10n.planWeekRange(
      fmt.format(parseApiDate(from)),
      fmt.format(parseApiDate(shiftApiDate(from, 6))),
    );
    return Scaffold(
      appBar: AppBar(
        title: Semantics(header: true, child: Text(l10n.habitsTitle)),
        actions: [
          IconButton(
            key: const Key('habitsChoose'),
            tooltip: l10n.habitsChoose,
            onPressed: week.hasValue ? () => _choose(from) : null,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(habitWeekProvider(from).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('habitsPreviousWeek'),
                  tooltip: l10n.planPreviousWeek,
                  onPressed: () => weekNav.shift(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    range,
                    key: const Key('habitsWeekRange'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!isCurrent)
                  IconButton(
                    tooltip: l10n.planThisWeek,
                    onPressed: weekNav.goToCurrent,
                    icon: const Icon(Icons.today_rounded),
                  ),
                IconButton(
                  key: const Key('habitsNextWeek'),
                  tooltip: l10n.planNextWeek,
                  onPressed: () => weekNav.shift(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text(
                l10n.habitsIntro,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            ...switch (week) {
              AsyncValue(:final value?) when value.active.isEmpty => [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Text(
                        l10n.habitsEmpty,
                        key: const Key('habitsEmpty'),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const Key('habitsChooseEmpty'),
                        onPressed: () => _choose(from),
                        icon: const Icon(Icons.tune_rounded),
                        label: Text(l10n.habitsChoose),
                      ),
                    ],
                  ),
                ),
              ],
              AsyncValue(:final value?) => [
                for (final h in value.active)
                  _HabitCard(
                    key: Key('habit_${h.kind.name}'),
                    habit: h,
                    week: value,
                    saving: _saving,
                    onToggle: (day) => _toggle(from, h, day),
                  ),
              ],
              AsyncValue(:final error?) => [
                ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(habitWeekProvider(from)),
                ),
              ],
              _ => [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    super.key,
    required this.habit,
    required this.week,
    required this.saving,
    required this.onToggle,
  });

  final Habit habit;
  final HabitWeek week;
  final Set<String> saving;
  final ValueChanged<HabitDay> onToggle;

  String _message(AppLocalizations l10n) {
    if (habit.reached) return l10n.habitReached;
    if (week.isFuture) return l10n.habitFutureWeek;
    if (week.isPast) return l10n.habitPastWeek(habit.doneCount);
    return l10n.habitInProgress;
  }

  bool _canToggle(HabitDay day) {
    if (!habit.manual || day.status == HabitDayStatus.upcoming) return false;
    final oldest = shiftApiDate(week.today, -checkinPastDays);
    return day.date.compareTo(oldest) >= 0 &&
        day.date.compareTo(week.today) <= 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(habitIcon(habit.kind), color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    habitTitle(l10n, habit.kind),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  l10n.habitProgress(habit.doneCount, habit.targetDays),
                  key: Key('habitProgress_${habit.kind.name}'),
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final day in habit.days)
                  Expanded(
                    child: _DayDot(
                      key: Key('habitDay_${habit.kind.name}_${day.date}'),
                      day: day,
                      isToday: day.date == week.today,
                      busy: saving.contains('${habit.kind.name}-${day.date}'),
                      onTap: _canToggle(day) ? () => onToggle(day) : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                _message(l10n),
                key: Key('habitMessage_${habit.kind.name}'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    super.key,
    required this.day,
    required this.isToday,
    required this.busy,
    required this.onTap,
  });

  final HabitDay day;
  final bool isToday;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final date = parseApiDate(day.date);
    final weekday = DateFormat.E(context.localeName).format(date);
    final longDay = DateFormat.EEEE(context.localeName).format(date);
    // Neutral palette only: never an "error" color for a day without the habit.
    final (icon, color) = switch (day.status) {
      HabitDayStatus.done => (Icons.check_circle_rounded, scheme.primary),
      HabitDayStatus.pending => (
        Icons.radio_button_unchecked_rounded,
        scheme.primary,
      ),
      HabitDayStatus.notDone => (
        Icons.radio_button_unchecked_rounded,
        scheme.outline,
      ),
      HabitDayStatus.noData => (Icons.help_outline_rounded, scheme.outline),
      HabitDayStatus.upcoming => (Icons.circle_outlined, scheme.outlineVariant),
    };
    final label = switch (day.status) {
      HabitDayStatus.done => l10n.habitDayDone(longDay),
      HabitDayStatus.notDone => l10n.habitDayNotDone(longDay),
      HabitDayStatus.pending => l10n.habitDayPending(longDay),
      HabitDayStatus.noData => l10n.habitDayNoData(longDay),
      HabitDayStatus.upcoming => l10n.habitDayUpcoming(longDay),
    };
    return Semantics(
      container: true,
      button: onTap != null,
      label: label,
      hint: onTap != null ? l10n.habitDayToggleHint : null,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: busy ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                weekday,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(fontWeight: isToday ? FontWeight.bold : null),
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
              const SizedBox(height: 4),
              busy
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(icon, color: color, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
