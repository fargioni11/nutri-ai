import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/settings/app_settings.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/auth/presentation/auth_controller.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

class _MemoryPersistence implements SettingsPersistence {
  final values = <String, String>{};

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  group('AuthController', () {
    test('restores session then signs out when refresh fails', () async {
      final repo = FakeAuthRepository(user: testUser);
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(authControllerProvider, (_, _) {});
      addTearDown(sub.close);

      expect(container.read(authControllerProvider), isA<AuthRestoring>());
      await Future<void>.delayed(Duration.zero);
      expect(container.read(authControllerProvider), isA<AuthSignedIn>());

      repo.expireSession();
      await Future<void>.delayed(Duration.zero);
      final state = container.read(authControllerProvider);
      expect(state, isA<AuthSignedOut>());
      expect((state as AuthSignedOut).sessionExpired, isTrue);
    });

    test('completeOnboarding refreshes the user', () async {
      final repo = FakeAuthRepository(
        user: testUser.copyWith(onboardingCompleted: false),
      );
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(authControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await Future<void>.delayed(Duration.zero);

      repo.markOnboarded();
      await container
          .read(authControllerProvider.notifier)
          .completeOnboarding();

      final state = container.read(authControllerProvider) as AuthSignedIn;
      expect(state.user.onboardingCompleted, isTrue);
    });
  });

  group('SettingsController', () {
    test('persists theme, language and haptics', () async {
      final persistence = _MemoryPersistence();
      final container = ProviderContainer(
        overrides: [settingsPersistenceProvider.overrideWithValue(persistence)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsControllerProvider.notifier);

      await controller.setThemeMode(ThemeMode.dark);
      await controller.setLanguage('en');
      await controller.setHaptics(false);

      final s = container.read(settingsControllerProvider);
      expect(s.themeMode, ThemeMode.dark);
      expect(s.locale, const Locale('en'));
      expect(persistence.values, {
        'theme': 'dark',
        'language': 'en',
        'haptics': 'false',
      });
      expect(AppSettings.fromMap(persistence.values).themeMode, ThemeMode.dark);

      await controller.setLanguage(null);
      expect(persistence.values['language'], 'system');
      expect(AppSettings.fromMap(persistence.values).languageCode, isNull);
    });
  });
}
