import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/app_flow.dart';

/// Runs on a device/emulator: `flutter test integration_test`.
/// Uses fake repositories, so no backend is required.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('register → onboarding → search → add → dashboard', (
    tester,
  ) async {
    await runRegisterToDashboardFlow(tester);
  });
}
