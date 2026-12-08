/// Local reminders (ADR-0012): scheduled on the device only, opt-in, generic
/// texts without health data, never sent for something already done today.
library;

import '../../../core/models/meal_type.dart';
import '../../../core/utils/dates.dart';
import '../../diary/domain/diary_models.dart';

/// Closed set of reminders. Order is part of the notification id scheme.
enum ReminderKind {
  breakfast,
  lunch,
  dinner,
  water,
  habits;

  /// Meal this reminder invites to log (null for non-meal reminders).
  MealType? get meal => switch (this) {
    breakfast => MealType.breakfast,
    lunch => MealType.lunch,
    dinner => MealType.dinner,
    water || habits => null,
  };

  /// In-app route opened when the notification is tapped. Fixed per kind:
  /// the payload only carries the kind name, never a free-form route.
  String get route => switch (this) {
    breakfast || lunch || dinner => '/foods/search?meal=${meal!.name}',
    water => '/',
    habits => '/habits',
  };

  static ReminderKind? fromName(String? name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}

class ReminderSetting {
  const ReminderSetting({
    required this.enabled,
    required this.hour,
    required this.minute,
  }) : assert(hour >= 0 && hour < 24),
       assert(minute >= 0 && minute < 60);

  final bool enabled;
  final int hour;
  final int minute;

  ReminderSetting copyWith({bool? enabled, int? hour, int? minute}) =>
      ReminderSetting(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  String get hhmm =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Encoded as `on|08:30` / `off|08:30`.
  String encode() => '${enabled ? 'on' : 'off'}|$hhmm';

  /// Returns null for malformed values (the default is used instead).
  static ReminderSetting? decode(String? raw) {
    final m = RegExp(r'^(on|off)\|(\d{2}):(\d{2})$').firstMatch(raw ?? '');
    if (m == null) return null;
    final hour = int.parse(m.group(2)!);
    final minute = int.parse(m.group(3)!);
    if (hour > 23 || minute > 59) return null;
    return ReminderSetting(
      enabled: m.group(1) == 'on',
      hour: hour,
      minute: minute,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderSetting &&
      other.enabled == enabled &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(enabled, hour, minute);
}

class ReminderSettings {
  const ReminderSettings(this.byKind);

  /// Everything off (opt-in) with moderate default times.
  static const defaults = ReminderSettings({
    ReminderKind.breakfast: ReminderSetting(
      enabled: false,
      hour: 8,
      minute: 30,
    ),
    ReminderKind.lunch: ReminderSetting(enabled: false, hour: 13, minute: 0),
    ReminderKind.dinner: ReminderSetting(enabled: false, hour: 20, minute: 30),
    ReminderKind.water: ReminderSetting(enabled: false, hour: 16, minute: 0),
    ReminderKind.habits: ReminderSetting(enabled: false, hour: 21, minute: 0),
  });

  final Map<ReminderKind, ReminderSetting> byKind;

  ReminderSetting operator [](ReminderKind kind) =>
      byKind[kind] ?? defaults.byKind[kind]!;

  bool get anyEnabled => ReminderKind.values.any((k) => this[k].enabled);

  ReminderSettings withSetting(ReminderKind kind, ReminderSetting setting) =>
      ReminderSettings({...byKind, kind: setting});

  static String keyFor(ReminderKind kind) => 'reminder.${kind.name}';

  factory ReminderSettings.fromMap(Map<String, String> map) =>
      ReminderSettings({
        for (final k in ReminderKind.values)
          k: ReminderSetting.decode(map[keyFor(k)]) ?? defaults[k],
      });

  Map<String, String> toMap() => {
    for (final k in ReminderKind.values) keyFor(k): this[k].encode(),
  };
}

/// What is known about today, used to skip reminders already fulfilled.
/// Anything not known keeps its reminder (unknown ≠ done).
class TodayFacts {
  const TodayFacts({
    required this.date,
    this.loggedMeals = const {},
    this.waterReached = false,
  });

  factory TodayFacts.fromSummary(DaySummary summary) => TodayFacts(
    date: summary.date,
    loggedMeals: {
      for (final m in summary.meals)
        if (m.entries.isNotEmpty) m.mealType,
    },
    waterReached:
        summary.water.targetMl != null &&
        summary.water.totalMl >= summary.water.targetMl!,
  );

  /// `YYYY-MM-DD` the facts belong to.
  final String date;
  final Set<MealType> loggedMeals;
  final bool waterReached;

  bool fulfilled(ReminderKind kind) => switch (kind) {
    ReminderKind.water => waterReached,
    ReminderKind.habits => false,
    _ => loggedMeals.contains(kind.meal),
  };
}

class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.kind,
    required this.at,
  });

  final int id;
  final ReminderKind kind;

  /// Local wall-clock time.
  final DateTime at;

  @override
  String toString() => 'PlannedReminder($id, ${kind.name}, $at)';
}

/// Days ahead scheduled as one-shot notifications. 5 kinds × 7 days stays
/// well under the iOS limit of 64 pending notifications.
const reminderHorizonDays = 7;

/// Notification id: kind index × 10 + day offset (stable and unique).
int reminderId(ReminderKind kind, int dayOffset) => kind.index * 10 + dayOffset;

/// One-shot reminders for today and the next days. Today's reminder is
/// dropped when its time has passed or when [facts] (for [now]'s date) show
/// it is already done. Uses the y/m/d constructor so DST is respected.
List<PlannedReminder> planReminders(
  ReminderSettings settings,
  DateTime now, {
  TodayFacts? facts,
  int days = reminderHorizonDays,
}) {
  final today = toApiDate(now);
  final result = <PlannedReminder>[];
  for (final kind in ReminderKind.values) {
    final s = settings[kind];
    if (!s.enabled) continue;
    for (var offset = 0; offset < days; offset++) {
      final at = DateTime(
        now.year,
        now.month,
        now.day + offset,
        s.hour,
        s.minute,
      );
      if (!at.isAfter(now)) continue;
      if (offset == 0 && facts != null && facts.date == today) {
        if (facts.fulfilled(kind)) continue;
      }
      result.add(
        PlannedReminder(id: reminderId(kind, offset), kind: kind, at: at),
      );
    }
  }
  result.sort((a, b) => a.at.compareTo(b.at));
  return result;
}
