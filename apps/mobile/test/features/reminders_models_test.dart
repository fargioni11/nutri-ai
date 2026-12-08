import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/reminders/domain/reminders.dart';

import '../helpers/fixtures.dart';

ReminderSettings _on(Map<ReminderKind, (int, int)> times) {
  var s = ReminderSettings.defaults;
  for (final MapEntry(key: kind, value: (h, m)) in times.entries) {
    s = s.withSetting(kind, ReminderSetting(enabled: true, hour: h, minute: m));
  }
  return s;
}

void main() {
  final now = DateTime(2026, 12, 7, 10, 0); // Monday 10:00

  group('ReminderSettings', () {
    test('all reminders are off by default (opt-in)', () {
      expect(ReminderSettings.defaults.anyEnabled, isFalse);
      expect(ReminderSettings.fromMap(const {}).anyEnabled, isFalse);
    });

    test('round-trips through the settings store map', () {
      final s = _on({ReminderKind.lunch: (12, 45)});
      final back = ReminderSettings.fromMap(s.toMap());
      expect(back[ReminderKind.lunch], s[ReminderKind.lunch]);
      expect(back[ReminderKind.lunch].hhmm, '12:45');
      expect(s.toMap()['reminder.lunch'], 'on|12:45');
      expect(back[ReminderKind.dinner].enabled, isFalse);
    });

    test('malformed or out-of-range values fall back to the default', () {
      final s = ReminderSettings.fromMap(const {
        'reminder.lunch': 'on|25:00',
        'reminder.water': 'yes|10:00',
        'reminder.dinner': 'on|7:5',
        'reminder.habits': 'on|21:60',
      });
      for (final k in [
        ReminderKind.lunch,
        ReminderKind.water,
        ReminderKind.dinner,
        ReminderKind.habits,
      ]) {
        expect(s[k], ReminderSettings.defaults[k], reason: k.name);
      }
    });
  });

  group('planReminders', () {
    test('schedules a week ahead and skips times already past today', () {
      final plan = planReminders(
        _on({ReminderKind.breakfast: (8, 30), ReminderKind.lunch: (13, 0)}),
        now,
      );
      final breakfast = plan.where((p) => p.kind == ReminderKind.breakfast);
      final lunch = plan.where((p) => p.kind == ReminderKind.lunch);
      // 08:30 already passed today: tomorrow … +6.
      expect(breakfast.map((p) => p.at.day), [8, 9, 10, 11, 12, 13]);
      expect(lunch.map((p) => p.at.day), [7, 8, 9, 10, 11, 12, 13]);
      expect(lunch.first.at, DateTime(2026, 12, 7, 13, 0));
      expect(plan.map((p) => p.id).toSet().length, plan.length);
      final sorted = [...plan]..sort((a, b) => a.at.compareTo(b.at));
      expect(plan.map((p) => p.at), sorted.map((p) => p.at));
    });

    test('disabled reminders are not scheduled', () {
      expect(planReminders(ReminderSettings.defaults, now), isEmpty);
    });

    test('stays under the iOS limit of 64 pending notifications', () {
      final all = _on({for (final k in ReminderKind.values) k: (23, 0)});
      expect(planReminders(all, now).length, lessThanOrEqualTo(64));
    });

    test('a meal already logged today is not reminded today', () {
      final plan = planReminders(
        _on({ReminderKind.lunch: (13, 0), ReminderKind.dinner: (20, 30)}),
        now,
        facts: const TodayFacts(
          date: '2026-12-07',
          loggedMeals: {MealType.lunch},
        ),
      );
      final lunchDays = plan
          .where((p) => p.kind == ReminderKind.lunch)
          .map((p) => p.at.day);
      expect(lunchDays.first, 8);
      expect(plan.where((p) => p.kind == ReminderKind.dinner).first.at.day, 7);
    });

    test('facts from another day are ignored', () {
      final plan = planReminders(
        _on({ReminderKind.lunch: (13, 0)}),
        now,
        facts: const TodayFacts(
          date: '2026-12-06',
          loggedMeals: {MealType.lunch},
        ),
      );
      expect(plan.first.at, DateTime(2026, 12, 7, 13));
    });

    test('water reached skips today; habits are never skipped', () {
      final plan = planReminders(
        _on({ReminderKind.water: (16, 0), ReminderKind.habits: (21, 0)}),
        now,
        facts: const TodayFacts(date: '2026-12-07', waterReached: true),
      );
      expect(plan.where((p) => p.kind == ReminderKind.water).first.at.day, 8);
      expect(plan.where((p) => p.kind == ReminderKind.habits).first.at.day, 7);
    });

    test('keeps the wall-clock time across month boundaries', () {
      final plan = planReminders(
        _on({ReminderKind.dinner: (20, 30)}),
        DateTime(2026, 12, 29, 21, 0),
      );
      expect(plan.first.at, DateTime(2026, 12, 30, 20, 30));
      expect(plan.last.at, DateTime(2027, 1, 4, 20, 30));
    });
  });

  group('TodayFacts.fromSummary', () {
    test('reads logged meals and water', () {
      final summary = DaySummary.fromJson(daySummaryJsonWithUnknowns());
      final facts = TodayFacts.fromSummary(summary);
      expect(facts.date, '2026-12-07');
      expect(facts.loggedMeals, contains(MealType.breakfast));
      expect(facts.fulfilled(ReminderKind.breakfast), isTrue);
      expect(facts.fulfilled(ReminderKind.dinner), isFalse);
    });

    test('water without a target is unknown, so it is still reminded', () {
      const summary = DaySummary(
        date: '2026-12-07',
        totals: Nutrients(),
        meals: [],
        water: WaterSummary(totalMl: 3000, targetMl: null, entries: []),
      );
      expect(TodayFacts.fromSummary(summary).waterReached, isFalse);
    });
  });

  test('payload maps only to fixed routes', () {
    expect(ReminderKind.fromName('lunch')!.route, '/foods/search?meal=lunch');
    expect(ReminderKind.fromName('habits')!.route, '/habits');
    expect(ReminderKind.fromName('water')!.route, '/');
    expect(ReminderKind.fromName('/settings'), isNull);
    expect(ReminderKind.fromName(null), isNull);
  });
}
