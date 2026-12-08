import '../../../core/models/json_utils.dart';

/// Closed catalog (ADR-0011). There are no calorie-restriction habits.
enum HabitKind {
  logDay('log_day'),
  water('water'),
  fiber('fiber'),
  vegetables('vegetables'),
  movement('movement');

  const HabitKind(this.wireName);

  final String wireName;

  static HabitKind? fromJson(String? value) {
    for (final k in values) {
      if (k.wireName == value) return k;
    }
    return null;
  }
}

/// No "failed" state: a past day without the habit is neutral.
enum HabitDayStatus {
  done,
  notDone('not_done'),
  pending,
  noData('no_data'),
  upcoming;

  const HabitDayStatus([this._wire]);

  final String? _wire;

  String get wireName => _wire ?? name;

  static HabitDayStatus fromJson(String? value) =>
      values.firstWhere((s) => s.wireName == value, orElse: () => noData);
}

class HabitDay {
  const HabitDay({required this.date, required this.status});

  factory HabitDay.fromJson(Map<String, dynamic> json) => HabitDay(
    date: json['date'] as String,
    status: HabitDayStatus.fromJson(json['status'] as String?),
  );

  final String date;
  final HabitDayStatus status;
}

class Habit {
  const Habit({
    required this.kind,
    required this.manual,
    required this.available,
    required this.active,
    required this.targetDays,
    required this.days,
    required this.doneCount,
    required this.reached,
  });

  final HabitKind kind;
  final bool manual;
  final bool available;
  final bool active;
  final int targetDays;
  final List<HabitDay> days;
  final int doneCount;
  final bool reached;

  static Habit? fromJson(Map<String, dynamic> json) {
    final kind = HabitKind.fromJson(json['kind'] as String?);
    if (kind == null) return null; // newer server catalog: ignore unknown kinds
    return Habit(
      kind: kind,
      manual: json['mode'] == 'manual',
      available: json['available'] as bool? ?? false,
      active: json['active'] as bool? ?? false,
      targetDays: (json['targetDays'] as num).toInt(),
      days: asJsonList(json['days']).map(HabitDay.fromJson).toList(),
      doneCount: (json['doneCount'] as num).toInt(),
      reached: json['reached'] as bool? ?? false,
    );
  }
}

class HabitWeek {
  const HabitWeek({
    required this.from,
    required this.to,
    required this.today,
    required this.habits,
  });

  factory HabitWeek.fromJson(Map<String, dynamic> json) => HabitWeek(
    from: json['from'] as String,
    to: json['to'] as String,
    today: json['today'] as String,
    habits: [for (final h in asJsonList(json['habits'])) ?Habit.fromJson(h)],
  );

  final String from;
  final String to;
  final String today;
  final List<Habit> habits;

  List<Habit> get active => habits.where((h) => h.active).toList();

  bool get isPast => to.compareTo(today) < 0;
  bool get isFuture => from.compareTo(today) > 0;
}
