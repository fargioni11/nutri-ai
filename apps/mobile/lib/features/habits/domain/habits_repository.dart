import 'habits.dart';

abstract interface class HabitsRepository {
  Future<HabitWeek> week(String from);

  Future<void> configure(
    HabitKind kind, {
    required bool active,
    required int targetDays,
  });

  /// Manual habits only; idempotent.
  Future<void> setCheckin(HabitKind kind, String date, {required bool done});
}
