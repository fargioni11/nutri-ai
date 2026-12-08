import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/app.dart';
import 'package:nutri_ai/core/settings/app_settings.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/foods/data/food_providers.dart';
import 'package:nutri_ai/features/onboarding/data/profile_providers.dart';
import 'package:nutri_ai/features/onboarding/domain/profile_models.dart';
import 'package:nutri_ai/features/weight/data/weight_providers.dart';

import 'fakes.dart';
import 'pump.dart';

/// register → onboarding → search → add → dashboard, against fakes.
/// Shared by the widget test (runs here) and `integration_test/`.
Future<void> runRegisterToDashboardFlow(WidgetTester tester) async {
  final auth = FakeAuthRepository();
  final profile = FakeProfileRepository()..onSaved = auth.markOnboarded;
  final foods = FakeFoodRepository();
  final diary = FakeDiaryRepository(foods: foods.foods);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...baseOverrides(
          today: DateTime.now(),
          settings: const AppSettings(
            languageCode: 'es',
            hapticsEnabled: false,
          ),
        ),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profile),
        timezoneProviderProvider.overrideWithValue(
          const FakeTimezoneProvider(),
        ),
        foodRepositoryProvider.overrideWithValue(foods),
        diaryRepositoryProvider.overrideWithValue(diary),
        weightRepositoryProvider.overrideWithValue(FakeWeightRepository()),
      ],
      child: const NutriApp(),
    ),
  );
  await tester.pumpAndSettle();

  // Welcome → register.
  await tester.tap(find.byKey(const Key('welcomeRegister')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('displayName')), 'Ana');
  await tester.enterText(find.byKey(const Key('email')), 'ana@example.com');
  await tester.enterText(find.byKey(const Key('password')), 'una-clave-larga');
  await tester.tap(find.byKey(const Key('confirmAdult')));
  await tester.tap(find.byKey(const Key('acceptTerms')));
  await tester.ensureVisible(find.byKey(const Key('registerSubmit')));
  await tester.tap(find.byKey(const Key('registerSubmit')));
  await tester.pumpAndSettle();
  expect(auth.lastRegister?.confirmedAdult, isTrue);

  // Onboarding wizard.
  final next = find.byKey(const Key('onboardingNext'));
  await tester.tap(find.byKey(const Key('birthDateButton')));
  await tester.pumpAndSettle();
  final ok = MaterialLocalizations.of(
    tester.element(find.byType(DatePickerDialog)),
  ).okButtonLabel;
  await tester.tap(find.text(ok));
  await tester.pumpAndSettle();
  await tester.tap(next);
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('sex_female')));
  await tester.pump();
  await tester.tap(next);
  await tester.pumpAndSettle();

  await tester.enterText(find.byKey(const Key('heightField')), '165');
  await tester.enterText(find.byKey(const Key('weightField')), '62,5');
  await tester.pump();
  await tester.tap(next);
  await tester.pumpAndSettle();

  await tester.ensureVisible(find.byKey(const Key('activity_moderate')));
  await tester.tap(find.byKey(const Key('activity_moderate')));
  await tester.pump();
  await tester.tap(next);
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('goal_lose')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('rate_0.25')));
  await tester.tap(find.byKey(const Key('rate_0.25')));
  await tester.pump();
  await tester.tap(next);
  await tester.pumpAndSettle();

  // Review → submit.
  await tester.tap(next);
  await tester.pumpAndSettle();
  final input = profile.lastInput!;
  expect(input.goal, Goal.lose);
  expect(input.weeklyRateKg, 0.25);
  expect(input.weightKg, 62.5);
  expect(input.timezone, 'America/Argentina/Buenos_Aires');

  // Result with targets and friendly warning.
  expect(find.byKey(const Key('targetEnergy')), findsOneWidget);
  expect(find.textContaining('profesional de la salud'), findsOneWidget);
  await tester.scrollUntilVisible(
    find.byKey(const Key('onboardingStart')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.byKey(const Key('onboardingStart')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('onboardingStart')));
  await tester.pumpAndSettle();

  // Dashboard → add to breakfast.
  expect(find.byKey(const Key('dayTitle')), findsOneWidget);
  final list = find.descendant(
    of: find.byKey(const Key('dashboardList')),
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(
    find.byKey(const Key('addTo_breakfast')),
    200,
    scrollable: list,
  );
  await tester.ensureVisible(find.byKey(const Key('addTo_breakfast')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('addTo_breakfast')));
  await tester.pumpAndSettle();

  // Search (debounced).
  await tester.enterText(find.byKey(const Key('searchField')), 'manz');
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  expect(foods.queries, ['manz']);
  expect(find.text('Demo'), findsOneWidget);
  await tester.tap(find.byKey(const Key('food_food-apple')));
  await tester.pumpAndSettle();

  // Detail → add.
  await tester.scrollUntilVisible(
    find.byKey(const Key('addToDiary')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.byKey(const Key('addToDiary')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('addToDiary')));
  await tester.pumpAndSettle();
  expect(diary.added.single.foodId, 'food-apple');
  expect(find.byKey(const Key('addedCard')), findsOneWidget);
  await tester.scrollUntilVisible(
    find.byKey(const Key('addedDone')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.byKey(const Key('addedDone')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('addedDone')));
  await tester.pumpAndSettle();

  // Back on the dashboard with the new entry.
  await tester.scrollUntilVisible(
    find.text('Manzana'),
    200,
    scrollable: find.descendant(
      of: find.byKey(const Key('dashboardList')),
      matching: find.byType(Scrollable),
    ),
  );
  expect(find.text('Manzana'), findsOneWidget);
}
