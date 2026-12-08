import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/app.dart';
import 'package:nutri_ai/core/settings/app_settings.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/diary/presentation/dashboard_screen.dart';
import 'package:nutri_ai/features/foods/data/food_providers.dart';
import 'package:nutri_ai/features/foods/presentation/food_search_screen.dart';

import 'helpers/fakes.dart';
import 'helpers/fixtures.dart';
import 'helpers/pump.dart';

void main() {
  Future<FakeNotificationGateway> pumpApp(
    WidgetTester tester, {
    String? launch,
  }) async {
    final gateway = FakeNotificationGateway(launch: launch);
    final foods = FakeFoodRepository();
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
            notifications: gateway,
          ),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(user: testUser),
          ),
          foodRepositoryProvider.overrideWithValue(foods),
          diaryRepositoryProvider.overrideWithValue(
            FakeDiaryRepository(foods: foods.foods),
          ),
        ],
        child: const NutriApp(),
      ),
    );
    await tester.pumpAndSettle();
    return gateway;
  }

  testWidgets('a reminder that launched the app opens its screen after '
      'the session is restored', (tester) async {
    await pumpApp(tester, launch: 'lunch');
    expect(find.byType(FoodSearchScreen), findsOneWidget);
    // Back goes home (the reminder screen is stacked on the dashboard).
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('tapping a reminder while the app runs opens its screen', (
    tester,
  ) async {
    final gateway = await pumpApp(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    gateway.onTap!('dinner');
    await tester.pumpAndSettle();
    expect(find.byType(FoodSearchScreen), findsOneWidget);
    gateway.onTap!('water');
    await tester.pumpAndSettle();
    expect(find.byType(FoodSearchScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
