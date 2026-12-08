import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../db/settings_store.dart';
import '../providers.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode,
    this.hapticsEnabled = true,
  });

  final ThemeMode themeMode;

  /// `es`, `en` or null to follow the system.
  final String? languageCode;
  final bool hapticsEnabled;

  Locale? get locale => languageCode == null ? null : Locale(languageCode!);

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? Function()? languageCode,
    bool? hapticsEnabled,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    languageCode: languageCode != null ? languageCode() : this.languageCode,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
  );

  static const _themeKey = 'theme';
  static const _languageKey = 'language';
  static const _hapticsKey = 'haptics';

  factory AppSettings.fromMap(Map<String, String> map) => AppSettings(
    themeMode: ThemeMode.values.firstWhere(
      (m) => m.name == map[_themeKey],
      orElse: () => ThemeMode.system,
    ),
    languageCode: switch (map[_languageKey]) {
      'es' => 'es',
      'en' => 'en',
      _ => null,
    },
    hapticsEnabled: map[_hapticsKey] != 'false',
  );

  Map<String, String> toMap() => {
    _themeKey: themeMode.name,
    _languageKey: languageCode ?? 'system',
    _hapticsKey: hapticsEnabled.toString(),
  };
}

/// Persists settings as key/value pairs.
abstract interface class SettingsPersistence {
  Future<void> write(String key, String value);
}

class DriftSettingsPersistence implements SettingsPersistence {
  DriftSettingsPersistence(this._store);

  final SettingsStore _store;

  @override
  Future<void> write(String key, String value) => _store.write(key, value);
}

class NoopSettingsPersistence implements SettingsPersistence {
  const NoopSettingsPersistence();

  @override
  Future<void> write(String key, String value) async {}
}

/// Settings loaded before `runApp` (overridden in `main`).
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

final settingsPersistenceProvider = Provider<SettingsPersistence>(
  (ref) =>
      DriftSettingsPersistence(SettingsStore(ref.watch(appDatabaseProvider))),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  Future<void> setLanguage(String? code) =>
      _update(state.copyWith(languageCode: () => code));

  Future<void> setHaptics(bool enabled) =>
      _update(state.copyWith(hapticsEnabled: enabled));

  Future<void> _update(AppSettings next) async {
    state = next;
    final persistence = ref.read(settingsPersistenceProvider);
    for (final entry in next.toMap().entries) {
      await persistence.write(entry.key, entry.value);
    }
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);
