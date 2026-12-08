import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/diary/presentation/dashboard_screen.dart';
import 'package:nutri_ai/features/diary/presentation/widgets/energy_ring.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

void main() {
  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.descendant(
          of: find.byKey(const Key('dashboardList')),
          matching: find.byType(Scrollable),
        ),
      );

  FakeDiaryRepository repoWithUnknowns() => FakeDiaryRepository(
    days: {'2026-12-07': DaySummary.fromJson(daySummaryJsonWithUnknowns())},
  );

  testWidgets('unknown nutrients render as — with an incomplete-data hint', (
    tester,
  ) async {
    phoneSize(tester);
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [
        diaryRepositoryProvider.overrideWithValue(repoWithUnknowns()),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.byKey(const Key('energyConsumed')), findsOneWidget);
    expect(find.text('650'), findsOneWidget);
    expect(find.text('Quedan 1.350 kcal'), findsOneWidget);
    // Fiber total is null (unknown): shown as an em dash, never 0.
    expect(find.text('— / 28 g'), findsOneWidget);
    expect(find.text('0 / 28 g'), findsNothing);
    // Protein is partially unknown: lower bound marked with *.
    expect(find.text('30* / 120 g'), findsOneWidget);
    expect(find.byKey(const Key('incompleteHint')), findsOneWidget);
    expect(find.text('750 de 2.000 ml'), findsOneWidget);
    // Entry with unknown protein still shows its known kcal.
    await scrollTo(tester, find.text('Avena'));
    expect(find.text('Avena'), findsOneWidget);
    expect(find.text('300 kcal'), findsOneWidget);
  });

  testWidgets('energy ring exposes an accessible label', (tester) async {
    phoneSize(tester);
    final handle = tester.ensureSemantics();
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [
        diaryRepositoryProvider.overrideWithValue(repoWithUnknowns()),
      ],
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(RegExp(r'^Energía consumida: 650 de 2\.000')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.byType(EnergyRing)).label,
      contains('Quedan 1.350 kcal'),
    );
    expect(find.bySemanticsLabel('Fibra: — de 28 gramos'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no hint when data is complete; empty meals show empty state', (
    tester,
  ) async {
    phoneSize(tester);
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [
        diaryRepositoryProvider.overrideWithValue(FakeDiaryRepository()),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('incompleteHint')), findsNothing);
    await scrollTo(tester, find.byKey(const Key('meal_snack')));
    expect(find.text('Todavía no registraste nada.'), findsWidgets);
    // Totals with no entries are unknown, not zero.
    await tester.drag(
      find.byKey(const Key('dashboardList')),
      const Offset(0, 3000),
    );
    await tester.pumpAndSettle();
    expect(find.text('— / 120 g'), findsOneWidget);
  });

  testWidgets('quick add water calls the repository and refreshes', (
    tester,
  ) async {
    phoneSize(tester);
    final repo = FakeDiaryRepository();
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [diaryRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('addWater250')));
    await tester.tap(find.byKey(const Key('addWater250')));
    await tester.pumpAndSettle();

    expect(repo.waters['2026-12-07'], 250);
    expect(find.text('250 de 2.000 ml'), findsOneWidget);
  });

  testWidgets('shows offline banner with cached data and error retry', (
    tester,
  ) async {
    phoneSize(tester);
    final repo = repoWithUnknowns()..fromCache = true;
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [diaryRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offlineBanner')), findsOneWidget);
  });

  testWidgets('error state offers retry', (tester) async {
    phoneSize(tester);
    final repo = FakeDiaryRepository()..dayError = Exception('boom');
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [diaryRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pumpAndSettle();
    expect(find.text('Reintentar'), findsOneWidget);

    repo.dayError = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Reintentar'), findsNothing);
    expect(find.byKey(const Key('energyConsumed')), findsOneWidget);
  });

  testWidgets('no overflow at 1.5x text scale (es and en)', (tester) async {
    phoneSize(tester);
    for (final locale in const [Locale('es'), Locale('en')]) {
      await pumpScreen(
        tester,
        const DashboardScreen(),
        locale: locale,
        textScale: 1.5,
        overrides: [
          diaryRepositoryProvider.overrideWithValue(repoWithUnknowns()),
        ],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Scroll through the whole list to lay out every card.
      await tester.drag(
        find.byKey(const Key('dashboardList')),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('day navigation goes back and cannot go past today', (
    tester,
  ) async {
    phoneSize(tester);
    await pumpScreen(
      tester,
      const DashboardScreen(),
      overrides: [
        diaryRepositoryProvider.overrideWithValue(FakeDiaryRepository()),
      ],
    );
    await tester.pumpAndSettle();

    final next = tester.widget<IconButton>(find.byKey(const Key('nextDay')));
    expect(next.onPressed, isNull);

    await tester.tap(find.byKey(const Key('previousDay')));
    await tester.pumpAndSettle();
    expect(find.text('Ayer'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nextDay')));
    await tester.pumpAndSettle();
    expect(find.text('Hoy'), findsOneWidget);
  });
}
