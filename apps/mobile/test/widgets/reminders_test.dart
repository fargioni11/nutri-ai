import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/settings/app_settings.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/auth/presentation/auth_controller.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/diary/presentation/diary_providers.dart';
import 'package:nutri_ai/features/reminders/data/reminders_providers.dart';
import 'package:nutri_ai/features/reminders/domain/reminders.dart';
import 'package:nutri_ai/features/reminders/presentation/reminders_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

class _RecordingPersistence implements SettingsPersistence {
  final writes = <String, String>{};

  @override
  Future<void> write(String key, String value) async => writes[key] = value;
}

ReminderSettings _on(List<ReminderKind> kinds) {
  var s = ReminderSettings.defaults;
  for (final k in kinds) {
    s = s.withSetting(k, s[k].copyWith(enabled: true));
  }
  return s;
}

/// Lets the async chain (session restore → today's facts → schedule) and
/// Riverpod's scheduled rebuilds run.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(Duration.zero);
  }
}

void main() {
  group('reminder sync', () {
    late FakeNotificationGateway gateway;
    late FakeDiaryRepository diary;
    late FakeAuthRepository auth;

    ProviderContainer container({
      ReminderSettings? settings,
      String? launch,
      List<Override> extra = const [],
    }) {
      gateway = FakeNotificationGateway(launch: launch);
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          ...baseOverrides(
            settings: const AppSettings(languageCode: 'es'),
            notifications: gateway,
          ),
          reminderClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 7, 10),
          ),
          authRepositoryProvider.overrideWithValue(auth),
          diaryRepositoryProvider.overrideWithValue(diary),
          initialReminderSettingsProvider.overrideWithValue(
            settings ?? _on([ReminderKind.lunch, ReminderKind.water]),
          ),
          ...extra,
        ],
      );
      addTearDown(c.dispose);
      c.listen(reminderTapHandlerProvider, (_, _) {});
      c.listen(remindersSyncProvider, (_, _) {});
      return c;
    }

    setUp(() {
      diary = FakeDiaryRepository();
      auth = FakeAuthRepository(user: testUser);
    });

    testWidgets('schedules a week of generic reminders when signed in', (
      tester,
    ) async {
      container();
      await settle(tester);
      expect(gateway.scheduled, hasLength(14));
      expect(gateway.channelName, 'Recordatorios');
      final first = gateway.scheduled.first;
      expect(first.at, DateTime(2026, 12, 7, 13));
      expect(first.payload, 'lunch');
      expect(first.title, 'Nutri AI');
      expect(first.body, 'Cuando puedas, ¿registramos el almuerzo?');
      // No numbers (calories, amounts) or health data in any notification.
      for (final n in gateway.scheduled) {
        expect(RegExp(r'\d').hasMatch(n.body), isFalse, reason: n.body);
      }
    });

    testWidgets('skips today once it is done and re-plans on changes', (
      tester,
    ) async {
      final c = container();
      await settle(tester);
      expect(
        gateway.scheduled.where((n) => n.at.day == 7).map((n) => n.payload),
        ['lunch', 'water'],
      );

      diary.waters['2026-12-07'] = 2000; // target is 2000 ml
      c.invalidate(daySummaryProvider('2026-12-07'));
      await settle(tester);
      expect(
        gateway.scheduled.where((n) => n.at.day == 7).map((n) => n.payload),
        ['lunch'],
      );
      expect(gateway.scheduled, hasLength(13));
    });

    testWidgets('if today cannot be read, reminders still go out', (
      tester,
    ) async {
      diary.dayError = Exception('offline, no cache');
      container();
      await settle(tester);
      expect(gateway.scheduled, hasLength(14));
    });

    testWidgets('signed out: nothing is scheduled; logout cancels', (
      tester,
    ) async {
      final c = container();
      await settle(tester);
      expect(gateway.scheduled, isNotEmpty);
      await c.read(authControllerProvider.notifier).logout();
      await settle(tester);
      expect(gateway.scheduled, isEmpty);
    });

    testWidgets('changing a setting re-plans', (tester) async {
      final c = container(settings: ReminderSettings.defaults);
      await settle(tester);
      expect(gateway.scheduled, isEmpty);
      await c
          .read(remindersControllerProvider.notifier)
          .setEnabled(ReminderKind.habits, true);
      await settle(tester);
      expect(gateway.scheduled.map((n) => n.payload).toSet(), {'habits'});
      await c
          .read(remindersControllerProvider.notifier)
          .setTime(ReminderKind.habits, 22, 15);
      await settle(tester);
      expect(gateway.scheduled.first.at, DateTime(2026, 12, 7, 22, 15));
    });

    testWidgets('taps become a fixed pending route; unknown are ignored', (
      tester,
    ) async {
      final c = container(launch: 'habits');
      await settle(tester);
      expect(c.read(pendingReminderRouteProvider), '/habits');
      c.read(pendingReminderRouteProvider.notifier).take();
      gateway.onTap!('/settings');
      expect(c.read(pendingReminderRouteProvider), isNull);
      gateway.onTap!('lunch');
      expect(c.read(pendingReminderRouteProvider), '/foods/search?meal=lunch');
    });
  });

  group('RemindersScreen', () {
    late FakeNotificationGateway gateway;
    late _RecordingPersistence persistence;

    Future<void> pump(WidgetTester tester, {bool grant = true}) async {
      gateway = FakeNotificationGateway(grant: grant);
      persistence = _RecordingPersistence();
      await pumpScreen(
        tester,
        const RemindersScreen(),
        notifications: gateway,
        persistence: persistence,
      );
      await tester.pumpAndSettle();
    }

    bool switchValue(WidgetTester tester, ReminderKind kind) => tester
        .widget<SwitchListTile>(find.byKey(Key('reminderSwitch_${kind.name}')))
        .value;

    testWidgets('lists every reminder off, with privacy notes', (tester) async {
      await pump(tester);
      for (final k in ReminderKind.values) {
        expect(switchValue(tester, k), isFalse, reason: k.name);
      }
      expect(find.text('Almuerzo'), findsOneWidget);
      expect(find.text('Todos los días a las 13:00'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('no muestran calorías'),
        200,
      );
      expect(find.textContaining('no muestran calorías'), findsOneWidget);
      expect(gateway.permissionRequests, 0);
    });

    testWidgets('turning one on asks for permission and saves it', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('reminderSwitch_lunch')));
      await tester.pumpAndSettle();
      expect(gateway.permissionRequests, 1);
      expect(switchValue(tester, ReminderKind.lunch), isTrue);
      expect(persistence.writes['reminder.lunch'], 'on|13:00');
      expect(find.byKey(const Key('remindersPermissionCard')), findsNothing);
    });

    testWidgets('denied permission keeps it off and offers settings', (
      tester,
    ) async {
      await pump(tester, grant: false);
      await tester.tap(find.byKey(const Key('reminderSwitch_dinner')));
      await tester.pumpAndSettle();
      expect(switchValue(tester, ReminderKind.dinner), isFalse);
      expect(persistence.writes, isEmpty);
      expect(find.textContaining('permití las notificaciones'), findsOneWidget);
      await tester.tap(find.byKey(const Key('remindersOpenSettings')));
      expect(gateway.openSettingsCalls, 1);
    });

    testWidgets('changes the time with the time picker', (tester) async {
      await pump(tester);
      await tester.ensureVisible(find.byKey(const Key('reminderTime_water')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reminderTime_water')));
      await tester.pumpAndSettle();
      // Switch the picker to text input and type 17:45.
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '17');
      await tester.enterText(fields.at(1), '45');
      await tester.tap(find.text('ACEPTAR'));
      await tester.pumpAndSettle();
      expect(persistence.writes['reminder.water'], 'off|17:45');
      expect(find.text('Todos los días a las 17:45'), findsOneWidget);
    });

    testWidgets('large text does not overflow', (tester) async {
      gateway = FakeNotificationGateway();
      await pumpScreen(
        tester,
        const RemindersScreen(),
        notifications: gateway,
        textScale: 1.5,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
