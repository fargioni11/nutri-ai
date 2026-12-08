import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/coach/presentation/coach_memory_screen.dart';
import '../../features/coach/presentation/coach_screen.dart';
import '../../features/diary/presentation/dashboard_screen.dart';
import '../../features/habits/presentation/habits_screen.dart';
import '../../features/subscription/presentation/subscription_screen.dart';
import '../../features/health_data/presentation/health_import_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/plan/presentation/plan_screen.dart';
import '../../features/shopping/presentation/shopping_list_screen.dart';
import '../../features/recipes/presentation/recipe_detail_screen.dart';
import '../../features/recipes/presentation/recipe_editor_screen.dart';
import '../../features/recipes/presentation/recipes_screen.dart';
import '../../features/barcode/presentation/barcode_scan_screen.dart';
import '../../features/ai/presentation/ai_log_screen.dart';
import '../../features/foods/presentation/create_food_screen.dart';
import '../../features/foods/presentation/food_detail_screen.dart';
import '../../features/foods/presentation/food_search_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/weight/presentation/weight_screen.dart';
import '../l10n/l10n.dart';
import '../models/meal_type.dart';
import '../utils/dates.dart';

const _publicRoutes = {'/welcome', '/login', '/register'};

/// Pure redirect rules (unit-testable).
String? authRedirect(AuthState auth, String location) {
  switch (auth) {
    case AuthRestoring():
      return location == '/splash' ? null : '/splash';
    case AuthSignedOut(:final sessionExpired):
      if (_publicRoutes.contains(location)) return null;
      // Refresh failed mid-session: go straight to login.
      return sessionExpired ? '/login' : '/welcome';
    case AuthSignedIn(:final user):
      if (!user.onboardingCompleted) {
        return location == '/onboarding' ? null : '/onboarding';
      }
      if (_publicRoutes.contains(location) ||
          location == '/splash' ||
          location == '/onboarding') {
        return '/';
      }
      return null;
  }
}

MealType _meal(GoRouterState state) =>
    MealType.fromJson(state.uri.queryParameters['meal'] ?? 'snack');

String _date(GoRouterState state) {
  final raw = state.uri.queryParameters['date'];
  return tryParseApiDate(raw) == null ? toApiDate(DateTime.now()) : raw!;
}

/// Only a well-formed code is forwarded (deep links are untrusted input).
String? _barcode(GoRouterState state) {
  final raw = state.uri.queryParameters['barcode'];
  return raw != null && RegExp(r'^\d{8,14}$').hasMatch(raw) ? raw : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/foods/search',
        builder: (_, state) =>
            FoodSearchScreen(meal: _meal(state), date: _date(state)),
      ),
      GoRoute(
        path: '/ai/log',
        builder: (_, state) =>
            AiLogScreen(meal: _meal(state), date: _date(state)),
      ),
      GoRoute(
        path: '/foods/new',
        builder: (_, state) => CreateFoodScreen(
          meal: _meal(state),
          date: _date(state),
          barcode: _barcode(state),
        ),
      ),
      GoRoute(
        path: '/recipes',
        builder: (_, state) =>
            RecipesScreen(meal: _meal(state), date: _date(state)),
      ),
      GoRoute(
        path: '/recipes/new',
        builder: (_, state) =>
            RecipeEditorScreen(meal: _meal(state), date: _date(state)),
      ),
      GoRoute(
        path: '/recipes/:id',
        builder: (_, state) => RecipeDetailScreen(
          recipeId: state.pathParameters['id']!,
          meal: _meal(state),
          date: _date(state),
        ),
      ),
      GoRoute(
        path: '/recipes/:id/edit',
        builder: (_, state) => RecipeEditorScreen(
          recipeId: state.pathParameters['id']!,
          meal: _meal(state),
          date: _date(state),
        ),
      ),
      GoRoute(
        path: '/barcode',
        builder: (_, state) =>
            BarcodeScanScreen(meal: _meal(state), date: _date(state)),
      ),
      GoRoute(
        path: '/foods/:id',
        builder: (_, state) => FoodDetailScreen(
          foodId: state.pathParameters['id']!,
          meal: _meal(state),
          date: _date(state),
          origin: EntryOrigin.fromJson(state.uri.queryParameters['origin']),
        ),
      ),
      GoRoute(path: '/shopping', builder: (_, _) => const ShoppingListScreen()),
      GoRoute(path: '/habits', builder: (_, _) => const HabitsScreen()),
      GoRoute(path: '/reminders', builder: (_, _) => const RemindersScreen()),
      GoRoute(
        path: '/health-import',
        builder: (_, _) => const HealthImportScreen(),
      ),
      GoRoute(
        path: '/subscription',
        builder: (_, _) => const SubscriptionScreen(),
      ),
      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
      GoRoute(
        path: '/coach/memory',
        builder: (_, _) => const CoachMemoryScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/plan', builder: (_, _) => const PlanScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/weight', builder: (_, _) => const WeightScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/coach', builder: (_, _) => const CoachScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today_rounded),
            label: l10n.navToday,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month_rounded),
            label: l10n.navPlan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.monitor_weight_outlined),
            selectedIcon: const Icon(Icons.monitor_weight_rounded),
            label: l10n.navWeight,
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: const Icon(Icons.chat_bubble_rounded),
            label: l10n.navCoach,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Icon(
          Icons.eco_rounded,
          size: 64,
          color: scheme.primary,
          semanticLabel: context.l10n.loading,
        ),
      ),
    );
  }
}
