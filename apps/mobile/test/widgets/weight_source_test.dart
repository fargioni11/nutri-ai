import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/features/weight/data/weight_providers.dart';
import 'package:nutri_ai/features/weight/domain/weight.dart';
import 'package:nutri_ai/features/weight/presentation/weight_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  test('weight source is parsed; absent means manual', () {
    expect(
      WeightEntry.fromJson(const {
        'id': 'a',
        'date': '2026-12-07',
        'weightKg': 64.5,
      }).source,
      WeightSource.manual,
    );
    expect(
      WeightEntry.fromJson(const {
        'id': 'a',
        'date': '2026-12-07',
        'weightKg': 64.5,
        'source': 'health',
      }).source,
      WeightSource.health,
    );
  });

  testWidgets('imported weights are labelled and the import is reachable', (
    tester,
  ) async {
    final repo = FakeWeightRepository()
      ..items.addAll(const [
        WeightEntry(
          id: 'a',
          date: '2026-12-06',
          weightKg: 64.9,
          source: WeightSource.health,
        ),
        WeightEntry(id: 'b', date: '2026-12-07', weightKg: 64.5),
      ]);
    await pumpScreen(
      tester,
      const WeightScreen(),
      overrides: [weightRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('openHealthImport')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('De Salud'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('De Salud'), findsOneWidget);
  });
}
