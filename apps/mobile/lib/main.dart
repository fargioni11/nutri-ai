import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/db/settings_store.dart';
import 'core/providers.dart';
import 'core/settings/app_settings.dart';
import 'features/reminders/data/reminders_providers.dart';
import 'features/reminders/domain/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final stored = await SettingsStore(db).readAll();
  final initialSettings = AppSettings.fromMap(stored);
  runApp(
    ProviderScope(
      // Errors are surfaced with explicit retry buttons instead.
      retry: (_, _) => null,
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(initialSettings),
        initialReminderSettingsProvider.overrideWithValue(
          ReminderSettings.fromMap(stored),
        ),
      ],
      child: const NutriApp(),
    ),
  );
}
