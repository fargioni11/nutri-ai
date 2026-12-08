import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/auth/presentation/login_screen.dart';
import 'package:nutri_ai/features/auth/presentation/register_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  group('LoginScreen', () {
    testWidgets('shows validation errors and does not submit', (tester) async {
      final auth = FakeAuthRepository();
      await pumpScreen(
        tester,
        const LoginScreen(),
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
      );

      await tester.tap(find.byKey(const Key('loginSubmit')));
      await tester.pump();

      expect(find.text('Ingresá tu email'), findsOneWidget);
      expect(find.text('Ingresá tu contraseña'), findsOneWidget);
      expect(auth.loginCalls, isEmpty);

      await tester.enterText(find.byKey(const Key('email')), 'no-es-email');
      await tester.tap(find.byKey(const Key('loginSubmit')));
      await tester.pump();
      expect(find.text('Ingresá un email válido'), findsOneWidget);
      expect(auth.loginCalls, isEmpty);
    });

    testWidgets('submits trimmed email and password', (tester) async {
      final auth = FakeAuthRepository();
      await pumpScreen(
        tester,
        const LoginScreen(),
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
      );

      await tester.enterText(
        find.byKey(const Key('email')),
        ' ana@example.com ',
      );
      await tester.enterText(find.byKey(const Key('password')), 'secreto123');
      await tester.tap(find.byKey(const Key('loginSubmit')));
      await tester.pumpAndSettle();

      expect(auth.loginCalls, [('ana@example.com', 'secreto123')]);
    });

    testWidgets('maps 401 to a friendly invalid-credentials message', (
      tester,
    ) async {
      final auth = FakeAuthRepository()
        ..loginFailure = const AppFailure(
          kind: FailureKind.unauthorized,
          status: 401,
        );
      await pumpScreen(
        tester,
        const LoginScreen(),
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
      );

      await tester.enterText(find.byKey(const Key('email')), 'ana@example.com');
      await tester.enterText(find.byKey(const Key('password')), 'equivocada');
      await tester.tap(find.byKey(const Key('loginSubmit')));
      await tester.pumpAndSettle();

      expect(find.text('Email o contraseña incorrectos.'), findsOneWidget);
    });
  });

  group('RegisterScreen', () {
    testWidgets('requires password >= 10, adult and terms checkboxes', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      await pumpScreen(
        tester,
        const RegisterScreen(),
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
      );

      await tester.enterText(find.byKey(const Key('email')), 'ana@example.com');
      await tester.enterText(find.byKey(const Key('password')), 'corta');
      await tester.ensureVisible(find.byKey(const Key('registerSubmit')));
      await tester.tap(find.byKey(const Key('registerSubmit')));
      await tester.pump();

      expect(
        find.text('La contraseña debe tener al menos 10 caracteres'),
        findsOneWidget,
      );
      expect(
        find.text('Necesitás confirmar que tenés 18 años o más'),
        findsOneWidget,
      );
      expect(
        find.text('Necesitás aceptar los términos para continuar'),
        findsOneWidget,
      );
      expect(auth.lastRegister, isNull);

      await tester.enterText(
        find.byKey(const Key('password')),
        'larga-y-segura',
      );
      await tester.tap(find.byKey(const Key('confirmAdult')));
      await tester.tap(find.byKey(const Key('acceptTerms')));
      await tester.ensureVisible(find.byKey(const Key('registerSubmit')));
      await tester.tap(find.byKey(const Key('registerSubmit')));
      await tester.pumpAndSettle();

      final input = auth.lastRegister!;
      expect(input.email, 'ana@example.com');
      expect(input.confirmedAdult, isTrue);
      expect(input.acceptedTermsVersion, '2026-12-draft');
      expect(input.locale, 'es-AR');
      expect(input.toJson().containsKey('displayName'), isFalse);
    });
  });
}
