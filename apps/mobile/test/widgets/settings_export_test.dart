import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/settings/data/data_export.dart';
import 'package:nutri_ai/features/settings/presentation/settings_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

class FakeExportRepository implements DataExportRepository {
  int downloads = 0;
  Object? failure;

  @override
  Future<ExportFile> download({DateTime? now}) async {
    downloads++;
    if (failure case final f?) throw f;
    return const ExportFile(
      bytes: [123, 125],
      filename: 'nutri-ai-export.json',
    );
  }
}

class FakeSharer implements ExportSharer {
  final shared = <ExportFile>[];
  bool completes = true;

  @override
  Future<bool> share(ExportFile file) async {
    shared.add(file);
    return completes;
  }
}

void main() {
  late FakeExportRepository repo;
  late FakeSharer sharer;

  setUp(() {
    repo = FakeExportRepository();
    sharer = FakeSharer();
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    await pumpScreen(
      tester,
      const SettingsScreen(),
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(user: testUser),
        ),
        dataExportRepositoryProvider.overrideWithValue(repo),
        exportSharerProvider.overrideWithValue(sharer),
      ],
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('exportData')), 200);
    await tester.pumpAndSettle();
  }

  testWidgets('warns about health data, then downloads and shares', (
    tester,
  ) async {
    await pumpSettings(tester);
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Incluye datos de salud'), findsOneWidget);
    expect(repo.downloads, 0); // nothing is downloaded before confirming

    await tester.tap(find.byKey(const Key('exportDataConfirm')));
    await tester.pumpAndSettle();
    expect(repo.downloads, 1);
    expect(sharer.shared.single.filename, 'nutri-ai-export.json');
    expect(find.text('Exportación lista'), findsOneWidget);
  });

  testWidgets('cancelling downloads nothing; dismissing the sheet is silent', (
    tester,
  ) async {
    await pumpSettings(tester);
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.downloads, 0);

    sharer.completes = false;
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportDataConfirm')));
    await tester.pumpAndSettle();
    expect(sharer.shared, hasLength(1));
    expect(find.text('Exportación lista'), findsNothing);
  });

  testWidgets('a failure is reported and can be retried', (tester) async {
    repo.failure = const AppFailure.network();
    await pumpSettings(tester);
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportDataConfirm')));
    await tester.pumpAndSettle();
    expect(sharer.shared, isEmpty);
    expect(find.byType(SnackBar), findsOneWidget);
    // The tile is enabled again.
    final tile = tester.widget<ListTile>(find.byKey(const Key('exportData')));
    expect(tile.onTap, isNotNull);
  });

  testWidgets('deleting the account warns that store subscriptions continue', (
    tester,
  ) async {
    await pumpSettings(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('deleteAccount')),
      200,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteAccount')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('eliminar la cuenta no la cancela'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('openSubscription')), findsOneWidget);
  });
}
