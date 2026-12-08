import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/utils/dates.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../diary/presentation/diary_providers.dart';
import '../domain/reminders.dart';
import 'notification_gateway.dart';

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => LocalNotificationGateway(),
);

/// Wall clock (reminders need the time of day; overridable in tests).
final reminderClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Reminder settings loaded before `runApp` (overridden in `main`).
final initialReminderSettingsProvider = Provider<ReminderSettings>(
  (ref) => ReminderSettings.defaults,
);

enum ReminderToggleResult { ok, permissionDenied }

/// Device-local reminder settings, persisted with the app settings store.
class RemindersController extends Notifier<ReminderSettings> {
  @override
  ReminderSettings build() => ref.watch(initialReminderSettingsProvider);

  /// Turning a reminder on asks for notification permission first (explicit
  /// opt-in); if it is denied the reminder stays off.
  Future<ReminderToggleResult> setEnabled(
    ReminderKind kind,
    bool enabled,
  ) async {
    if (enabled) {
      final granted = await ref
          .read(notificationGatewayProvider)
          .requestPermission();
      if (!granted) return ReminderToggleResult.permissionDenied;
    }
    await _update(kind, state[kind].copyWith(enabled: enabled));
    return ReminderToggleResult.ok;
  }

  Future<void> setTime(ReminderKind kind, int hour, int minute) =>
      _update(kind, state[kind].copyWith(hour: hour, minute: minute));

  Future<void> _update(ReminderKind kind, ReminderSetting setting) async {
    state = state.withSetting(kind, setting);
    await ref
        .read(settingsPersistenceProvider)
        .write(ReminderSettings.keyFor(kind), setting.encode());
  }
}

final remindersControllerProvider =
    NotifierProvider<RemindersController, ReminderSettings>(
      RemindersController.new,
    );

/// Route of a tapped reminder waiting to be opened by the home screen
/// (which only exists once the person is signed in).
class PendingReminderRoute extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? route) => state = route;

  /// Returns the route and clears it.
  String? take() {
    final route = state;
    state = null;
    return route;
  }
}

final pendingReminderRouteProvider =
    NotifierProvider<PendingReminderRoute, String?>(PendingReminderRoute.new);

/// Serializes gateway calls so the latest plan always wins.
class _SerialRunner {
  Future<void> _last = Future.value();

  void run(Future<void> Function() task) {
    _last = _last.then((_) => task()).catchError((Object _) {
      // Scheduling is best effort; nothing user-provided is logged.
    });
  }
}

String _languageCode(AppSettings settings) {
  final code =
      settings.languageCode ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return code == 'en' ? 'en' : 'es';
}

String _body(AppLocalizations l10n, ReminderKind kind) => switch (kind) {
  ReminderKind.breakfast => l10n.reminderBodyBreakfast,
  ReminderKind.lunch => l10n.reminderBodyLunch,
  ReminderKind.dinner => l10n.reminderBodyDinner,
  ReminderKind.water => l10n.reminderBodyWater,
  ReminderKind.habits => l10n.reminderBodyHabits,
};

final _serialRunnerProvider = Provider<_SerialRunner>((ref) => _SerialRunner());

/// Initializes notifications once and turns taps (including the one that
/// launched the app) into a pending route. Watched by the app root.
final reminderTapHandlerProvider = Provider<void>((ref) {
  final gateway = ref.watch(notificationGatewayProvider);

  // The payload is only a kind name, mapped to a fixed route.
  void onTap(String? payload) {
    final kind = ReminderKind.fromName(payload);
    if (kind != null) {
      ref.read(pendingReminderRouteProvider.notifier).set(kind.route);
    }
  }

  ref.read(_serialRunnerProvider).run(() async {
    await gateway.initialize(onTap: onTap);
    onTap(await gateway.launchPayload());
  });
});

/// Keeps the device's pending reminders in step with the settings, the
/// session and what was already done today. Watched by the app root.
final remindersSyncProvider = Provider<void>((ref) {
  final gateway = ref.watch(notificationGatewayProvider);
  final runner = ref.watch(_serialRunnerProvider);

  // Re-plan when the app comes back (the day may have changed).
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);

  final auth = ref.watch(authControllerProvider);
  final signedIn = auth is AuthSignedIn && auth.user.onboardingCompleted;
  final settings = ref.watch(remindersControllerProvider);
  if (!signedIn || !settings.anyEnabled) {
    // No reminders for a signed-out person (shared devices, privacy).
    runner.run(gateway.cancelAll);
    return;
  }

  final now = ref.read(reminderClockProvider)();
  final day = ref.watch(daySummaryProvider(toApiDate(now)));
  // Wait for today's facts; if they cannot be read, remind as usual.
  if (day.isLoading && !day.hasValue) return;
  final facts = switch (day.value) {
    final result? => TodayFacts.fromSummary(result.summary),
    null => null,
  };

  final l10n = lookupAppLocalizations(
    Locale(_languageCode(ref.watch(settingsControllerProvider))),
  );
  final planned = planReminders(settings, now, facts: facts);
  runner.run(
    () => gateway.replaceAll([
      for (final p in planned)
        ScheduledNotification(
          id: p.id,
          at: p.at,
          title: l10n.appTitle,
          body: _body(l10n, p.kind),
          payload: p.kind.name,
        ),
    ], channelName: l10n.remindersChannelName),
  );
});
