import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_flow.dart';

void main() {
  testWidgets('register → onboarding → search → add → dashboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await runRegisterToDashboardFlow(tester);
  });
}
