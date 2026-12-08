import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/features/health_data/data/health_gateway.dart';
import 'package:nutri_ai/features/health_data/domain/weight_import.dart';
import 'package:nutri_ai/features/health_data/presentation/health_import_screen.dart';
import 'package:nutri_ai/features/weight/data/weight_providers.dart';
import 'package:nutri_ai/features/weight/domain/weight.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

class FakeHealthGateway implements HealthGateway {
  FakeHealthGateway({
    this.store = HealthStore.healthConnect,
    this.state = HealthAvailability.available,
  });

  @override
  final HealthStore store;
  final HealthAvailability state;
  bool grant = true;
  bool fail = false;
  int requests = 0;
  int reads = 0;
  int installs = 0;
  List<WeightSample> samples = [];

  @override
  Future<HealthAvailability> availability() async => state;

  @override
  Future<void> install() async => installs++;

  @override
  Future<bool> requestWeightRead() async {
    requests++;
    return grant;
  }

  @override
  Future<List<WeightSample>> readWeights(DateTime from, DateTime to) async {
    reads++;
    if (fail) throw StateError('health store error');
    return samples;
  }
}

void main() {
  late FakeHealthGateway health;
  late FakeWeightRepository weights;

  setUp(() {
    health = FakeHealthGateway();
    weights = FakeWeightRepository();
  });

  Future<void> pumpImport(WidgetTester tester) async {
    await pumpScreen(
      tester,
      const HealthImportScreen(),
      overrides: [
        healthGatewayProvider.overrideWithValue(health),
        weightRepositoryProvider.overrideWithValue(weights),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nothing is read until the person asks; then they choose', (
    tester,
  ) async {
    health.samples = [
      WeightSample(at: DateTime(2026, 12, 6, 8), kg: 64.4),
      WeightSample(at: DateTime(2026, 12, 5, 8), kg: 64.9),
    ];
    weights.items.add(
      const WeightEntry(id: 'w', date: '2026-12-05', weightKg: 65.3),
    );
    await pumpImport(tester);
    expect(
      find.textContaining('Sólo pedimos permiso para leer tu peso'),
      findsOneWidget,
    );
    expect((health.requests, health.reads), (0, 0));

    await tester.tap(find.byKey(const Key('healthRead')));
    await tester.pumpAndSettle();
    expect((health.requests, health.reads), (1, 1));
    // The day already in the app is listed but not preselected.
    expect(find.textContaining('Reemplaza 65,3 kg'), findsOneWidget);
    expect(find.text('Importar 1 peso'), findsOneWidget);

    await tester.tap(find.byKey(const Key('healthImport')));
    await tester.pumpAndSettle();
    expect(
      weights.items.firstWhere((w) => w.date == '2026-12-06').source,
      WeightSource.health,
    );
    // The manual value was not overwritten without consent.
    final kept = weights.items.firstWhere((w) => w.date == '2026-12-05');
    expect((kept.weightKg, kept.source), (65.3, WeightSource.manual));
    expect(find.text('Importamos 1 peso.'), findsOneWidget);
    expect(find.byKey(const Key('healthDay_2026-12-06')), findsNothing);
  });

  testWidgets('replacing an app value requires selecting it', (tester) async {
    health.samples = [WeightSample(at: DateTime(2026, 12, 5, 8), kg: 64.9)];
    weights.items.add(
      const WeightEntry(id: 'w', date: '2026-12-05', weightKg: 65.3),
    );
    await pumpImport(tester);
    await tester.tap(find.byKey(const Key('healthRead')));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('healthImport')),
    );
    expect(button.onPressed, isNull);
    await tester.tap(find.byKey(const Key('healthDay_2026-12-05')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('healthImport')));
    await tester.pumpAndSettle();
    expect(weights.items.single.weightKg, 64.9);
    expect(weights.items.single.source, WeightSource.health);
  });

  testWidgets('a failed save stays selected for a retry', (tester) async {
    health.samples = [
      WeightSample(at: DateTime(2026, 12, 6, 8), kg: 64.4),
      WeightSample(at: DateTime(2026, 12, 5, 8), kg: 64.9),
    ];
    weights.failDates.add('2026-12-05');
    await pumpImport(tester);
    await tester.tap(find.byKey(const Key('healthRead')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('healthImport')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 no se pudieron guardar'), findsOneWidget);
    expect(find.text('Importar 1 peso'), findsOneWidget);
    weights.failDates.clear();
    await tester.tap(find.byKey(const Key('healthImport')));
    await tester.pumpAndSettle();
    expect(weights.items, hasLength(2));
  });

  testWidgets('denied Health Connect permission reads nothing', (tester) async {
    health.grant = false;
    await pumpImport(tester);
    await tester.tap(find.byKey(const Key('healthRead')));
    await tester.pumpAndSettle();
    expect(health.reads, 0);
    expect(find.textContaining('No se otorgó permiso'), findsOneWidget);
  });

  testWidgets('on iOS an empty read explains how to grant access', (
    tester,
  ) async {
    health = FakeHealthGateway(store: HealthStore.appleHealth)..grant = true;
    await pumpImport(tester);
    expect(find.textContaining('Apple Salud'), findsOneWidget);
    await tester.tap(find.byKey(const Key('healthRead')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ajustes › Salud'), findsOneWidget);
  });

  testWidgets('read errors are reported without crashing', (tester) async {
    health.fail = true;
    await pumpImport(tester);
    await tester.tap(find.byKey(const Key('healthRead')));
    await tester.pumpAndSettle();
    expect(
      find.text('No pudimos leer los datos de Salud. Probá de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('missing Health Connect offers the Play Store', (tester) async {
    health = FakeHealthGateway(state: HealthAvailability.needsInstall);
    await pumpImport(tester);
    expect(find.byKey(const Key('healthRead')), findsNothing);
    await tester.tap(find.byKey(const Key('healthInstall')));
    expect(health.installs, 1);
  });

  testWidgets('devices without a health store explain it', (tester) async {
    health = FakeHealthGateway(state: HealthAvailability.unsupported);
    await pumpImport(tester);
    expect(find.byKey(const Key('healthUnsupported')), findsOneWidget);
    expect(find.byKey(const Key('healthRead')), findsNothing);
  });
}
