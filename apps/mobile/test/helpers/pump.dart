import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/connectivity/connectivity_service.dart';
import 'package:nutri_ai/core/providers.dart';
import 'package:nutri_ai/core/settings/app_settings.dart';
import 'package:nutri_ai/core/theme/app_theme.dart';
import 'package:nutri_ai/features/diary/presentation/diary_providers.dart';
import 'package:nutri_ai/features/reminders/data/notification_gateway.dart';
import 'package:nutri_ai/features/reminders/data/reminders_providers.dart';
import 'package:nutri_ai/l10n/app_localizations.dart';

import 'fakes.dart';

/// Overrides every test needs: no platform channels, fixed "today".
List<Override> baseOverrides({
  DateTime? today,
  AppSettings settings = const AppSettings(hapticsEnabled: false),
  NotificationGateway? notifications,
  SettingsPersistence? persistence,
}) => [
  connectivityServiceProvider.overrideWithValue(
    const AlwaysOnlineConnectivityService(),
  ),
  settingsPersistenceProvider.overrideWithValue(
    persistence ?? const NoopSettingsPersistence(),
  ),
  initialSettingsProvider.overrideWithValue(settings),
  todayProvider.overrideWithValue(() => today ?? DateTime(2026, 12, 7)),
  notificationGatewayProvider.overrideWithValue(
    notifications ?? FakeNotificationGateway(),
  ),
];

/// Pumps [child] inside a localized MaterialApp (Spanish by default).
Future<void> pumpScreen(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  Locale locale = const Locale('es'),
  double textScale = 1,
  NotificationGateway? notifications,
  SettingsPersistence? persistence,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...baseOverrides(
          notifications: notifications,
          persistence: persistence,
        ),
        ...overrides,
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: child,
      ),
    ),
  );
}
