import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/utils/dates.dart';
import 'package:nutri_ai/features/habits/data/habits_providers.dart';
import 'package:nutri_ai/features/habits/domain/habits.dart';
import 'package:nutri_ai/features/habits/domain/habits_repository.dart';
import 'package:nutri_ai/features/habits/presentation/habits_screen.dart';

import '../helpers/pump.dart';

/// Server-like fake: today is Wednesday 2026-12-09 (week from Monday 7th).
class FakeHabitsRepository implements HabitsRepository {
  String today = '2026-12-09';
  final active = <HabitKind, bool>{};
  final targets = <HabitKind, int>{};
  final checkins = <(HabitKind, String)>{};
  final autoDone = <(HabitKind, String)>{};
  final unavailable = <HabitKind>{};
  final configured = <(HabitKind, bool, int)>[];
  final checkinCalls = <(HabitKind, String, bool)>[];
  final weeks = <String>[];

  static const defaults = {
    HabitKind.logDay: 5,
    HabitKind.water: 4,
    HabitKind.fiber: 3,
    HabitKind.vegetables: 4,
    HabitKind.movement: 3,
  };

  @override
  Future<HabitWeek> week(String from) async {
    weeks.add(from);
    final dates = [for (var i = 0; i < 7; i++) shiftApiDate(from, i)];
    return HabitWeek(
      from: from,
      to: dates.last,
      today: today,
      habits: [
        for (final kind in HabitKind.values)
          () {
            final manual =
                kind == HabitKind.vegetables || kind == HabitKind.movement;
            final days = [
              for (final d in dates)
                HabitDay(
                  date: d,
                  status: d.compareTo(today) > 0
                      ? HabitDayStatus.upcoming
                      : (manual ? checkins : autoDone).contains((kind, d))
                      ? HabitDayStatus.done
                      : d == today
                      ? HabitDayStatus.pending
                      : HabitDayStatus.notDone,
                ),
            ];
            final done = days
                .where((d) => d.status == HabitDayStatus.done)
                .length;
            final target = targets[kind] ?? defaults[kind]!;
            return Habit(
              kind: kind,
              manual: manual,
              available: !unavailable.contains(kind),
              active: active[kind] ?? false,
              targetDays: target,
              days: days,
              doneCount: done,
              reached: done >= target,
            );
          }(),
      ],
    );
  }

  @override
  Future<void> configure(
    HabitKind kind, {
    required bool active,
    required int targetDays,
  }) async {
    configured.add((kind, active, targetDays));
    this.active[kind] = active;
    targets[kind] = targetDays;
  }

  @override
  Future<void> setCheckin(
    HabitKind kind,
    String date, {
    required bool done,
  }) async {
    checkinCalls.add((kind, date, done));
    done ? checkins.add((kind, date)) : checkins.remove((kind, date));
  }
}

void main() {
  late FakeHabitsRepository repo;

  setUp(() => repo = FakeHabitsRepository());

  List<Override> overrides() => [
    habitsRepositoryProvider.overrideWithValue(repo),
  ];

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpScreen(tester, const HabitsScreen(), overrides: overrides());
    await tester.pumpAndSettle();
  }

  testWidgets('empty state leads to the chooser; turning a habit on saves it', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byKey(const Key('habitsEmpty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('habitsChooseEmpty')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('habitSwitch_vegetables')));
    await tester.pumpAndSettle();
    expect(repo.configured, [(HabitKind.vegetables, true, 4)]);
    expect(find.text('4 días por semana'), findsOneWidget);
    await tester.tap(find.byKey(const Key('habitTargetDecrease_vegetables')));
    await tester.pumpAndSettle();
    expect(repo.configured.last, (HabitKind.vegetables, true, 3));

    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('habit_vegetables')), findsOneWidget);
    expect(find.text('0 de 3 días'), findsOneWidget);
  });

  testWidgets('unavailable habits explain why and cannot be turned on', (
    tester,
  ) async {
    repo.unavailable.addAll({HabitKind.water, HabitKind.fiber});
    await pump(tester);
    await tester.tap(find.byKey(const Key('habitsChooseEmpty')));
    await tester.pumpAndSettle();
    expect(
      find.text('Completá tu perfil para tener este objetivo.'),
      findsNWidgets(2),
    );
    final water = tester.widget<SwitchListTile>(
      find.byKey(const Key('habitSwitch_water')),
    );
    expect(water.onChanged, isNull);
  });

  testWidgets('manual days toggle check-ins; upcoming and auto days do not', (
    tester,
  ) async {
    repo.active.addAll({HabitKind.movement: true, HabitKind.logDay: true});
    await pump(tester);

    await tester.tap(find.byKey(const Key('habitDay_movement_2026-12-08')));
    await tester.pumpAndSettle();
    expect(repo.checkinCalls, [(HabitKind.movement, '2026-12-08', true)]);
    expect(find.text('1 de 3 días'), findsOneWidget);

    await tester.tap(find.byKey(const Key('habitDay_movement_2026-12-08')));
    await tester.pumpAndSettle();
    expect(repo.checkinCalls.last, (HabitKind.movement, '2026-12-08', false));

    await tester.tap(find.byKey(const Key('habitDay_movement_2026-12-11')));
    await tester.tap(find.byKey(const Key('habitDay_logDay_2026-12-08')));
    await tester.pumpAndSettle();
    expect(repo.checkinCalls, hasLength(2));
  });

  testWidgets('never uses the error color; days have spoken labels', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    repo.active[HabitKind.logDay] = true;
    repo.autoDone.add((HabitKind.logDay, '2026-12-07'));
    await pump(tester);
    final error = Theme.of(tester.element(find.byType(HabitsScreen)))
        .colorScheme
        .error;
    final icons = tester.widgetList<Icon>(find.byType(Icon));
    expect(icons.where((i) => i.color == error), isEmpty);
    expect(find.bySemanticsLabel('lunes: hecho'), findsOneWidget);
    expect(find.bySemanticsLabel('martes: sin marcar'), findsOneWidget);
    expect(find.bySemanticsLabel('miércoles: todavía podés'), findsOneWidget);
    expect(find.bySemanticsLabel('jueves: próximamente'), findsOneWidget);
    expect(find.text('Cada día que sumás cuenta.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('reached and past-week messages are encouraging', (tester) async {
    repo
      ..active[HabitKind.logDay] = true
      ..targets[HabitKind.logDay] = 2
      ..autoDone.addAll({
        (HabitKind.logDay, '2026-12-07'),
        (HabitKind.logDay, '2026-12-08'),
      });
    await pump(tester);
    expect(find.text('Meta de la semana cumplida. ¡Bien ahí!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('habitsPreviousWeek')));
    await tester.pumpAndSettle();
    expect(repo.weeks.last, '2026-11-30');
    expect(
      find.text('Esta semana sumaste ningún día. La próxima empieza de cero.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('habitsNextWeek')));
    await tester.tap(find.byKey(const Key('habitsNextWeek')));
    await tester.pumpAndSettle();
    expect(find.text('La semana todavía no empezó.'), findsOneWidget);
  });
}
