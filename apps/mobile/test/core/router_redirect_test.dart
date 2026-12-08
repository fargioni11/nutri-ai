import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/router/app_router.dart';
import 'package:nutri_ai/features/auth/presentation/auth_controller.dart';

import '../helpers/fixtures.dart';

void main() {
  test('restoring session shows splash', () {
    expect(authRedirect(const AuthRestoring(), '/'), '/splash');
    expect(authRedirect(const AuthRestoring(), '/splash'), isNull);
  });

  test('signed out users only see public routes', () {
    expect(authRedirect(const AuthSignedOut(), '/'), '/welcome');
    expect(authRedirect(const AuthSignedOut(), '/login'), isNull);
    expect(authRedirect(const AuthSignedOut(), '/register'), isNull);
  });

  test('expired session (refresh failed) goes to login', () {
    expect(
      authRedirect(const AuthSignedOut(sessionExpired: true), '/'),
      '/login',
    );
  });

  test('pending onboarding forces the wizard', () {
    final user = testUser.copyWith(onboardingCompleted: false);
    expect(authRedirect(AuthSignedIn(user), '/'), '/onboarding');
    expect(authRedirect(AuthSignedIn(user), '/onboarding'), isNull);
  });

  test('onboarded users leave auth screens', () {
    expect(authRedirect(const AuthSignedIn(testUser), '/login'), '/');
    expect(authRedirect(const AuthSignedIn(testUser), '/onboarding'), '/');
    expect(authRedirect(const AuthSignedIn(testUser), '/weight'), isNull);
  });
}
