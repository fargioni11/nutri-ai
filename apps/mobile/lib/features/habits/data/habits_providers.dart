import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';
import '../../diary/presentation/diary_providers.dart';
import '../domain/habits.dart';
import '../domain/habits_repository.dart';
import 'remote_habits_repository.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => RemoteHabitsRepository(ref.watch(apiClientProvider)),
);

/// Monday (`YYYY-MM-DD`) of the week shown in the habits screen.
class SelectedHabitWeek extends Notifier<String> {
  @override
  String build() => toApiDate(startOfWeek(ref.read(todayProvider)()));

  void shift(int weeks) => state = shiftApiDate(state, 7 * weeks);

  void goToCurrent() => state = build();
}

final selectedHabitWeekProvider = NotifierProvider<SelectedHabitWeek, String>(
  SelectedHabitWeek.new,
);

/// Auto-disposed so a signed-out user never sees the previous user's data.
final habitWeekProvider = FutureProvider.autoDispose.family<HabitWeek, String>(
  (ref, from) => ref.watch(habitsRepositoryProvider).week(from),
);
