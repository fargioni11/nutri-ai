import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/reminders_providers.dart';

/// Locations where a reminder must wait (session or onboarding not ready).
const _notReady = {'/splash', '/welcome', '/login', '/register', '/onboarding'};

/// Opens the screen of a tapped reminder once the person is signed in and
/// the router has left the start-up screens. Called from the app root, which
/// is always visible (hidden widgets pause their subscriptions).
void listenReminderRoutes(WidgetRef ref) {
  void open() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(pendingReminderRouteProvider) == null) return;
      final auth = ref.read(authControllerProvider);
      if (auth is! AuthSignedIn || !auth.user.onboardingCompleted) return;
      final router = ref.read(routerProvider);
      final location = router.routerDelegate.currentConfiguration.uri.path;
      if (_notReady.contains(location)) {
        // The redirect away from splash has not happened yet: next frame.
        open();
        WidgetsBinding.instance.scheduleFrame();
        return;
      }
      final route = ref.read(pendingReminderRouteProvider.notifier).take();
      if (route == null) return;
      // Home is a shell route: go there instead of stacking it.
      route == '/' ? router.go(route) : router.push(route);
    });
  }

  ref.listen(pendingReminderRouteProvider, (_, next) {
    if (next != null) open();
  });
  ref.listen(authControllerProvider, (_, next) {
    if (next is AuthSignedIn) open();
  });
}
