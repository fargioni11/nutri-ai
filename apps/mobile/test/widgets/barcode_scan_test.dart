import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/theme/app_theme.dart';
import 'package:nutri_ai/features/barcode/presentation/barcode_scan_screen.dart';
import 'package:nutri_ai/features/barcode/presentation/barcode_scanner_view.dart';
import 'package:nutri_ai/features/foods/data/food_providers.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/features/foods/presentation/create_food_screen.dart';
import 'package:nutri_ai/l10n/app_localizations.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

const cookies = FoodDetail(
  id: 'food-cookies',
  name: 'Galletitas demo',
  source: demoSource,
  barcode: '2000000000015',
  energyKcalPer100g: 450,
  nutrientsPer100g: Nutrients(energyKcal: 450),
);

/// Stands in for the camera: tests call [detect] to simulate a scan.
class FakeScanner {
  ValueChanged<String>? _onDetected;
  bool paused = false;

  void detect(String value) => _onDetected?.call(value);

  BarcodeScannerViewBuilder get builder =>
      ({required onDetected, required paused}) {
        _onDetected = onDetected;
        this.paused = paused;
        return const ColoredBox(key: Key('fakeCamera'), color: Colors.black);
      };
}

void main() {
  late FakeFoodRepository foods;
  late FakeScanner scanner;

  setUp(() {
    foods = FakeFoodRepository(foods: [cookies]);
    scanner = FakeScanner();
  });

  Future<void> pumpScan(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, _) => TextButton(
            onPressed: () => context.push('/barcode'),
            child: const Text('START'),
          ),
        ),
        GoRoute(
          path: '/barcode',
          builder: (_, _) =>
              const BarcodeScanScreen(meal: MealType.snack, date: '2026-12-07'),
        ),
        GoRoute(
          path: '/foods/new',
          builder: (_, state) => Text('NEW ${state.uri.query}'),
        ),
        GoRoute(
          path: '/foods/:id',
          builder: (_, state) =>
              Text('DETAIL ${state.pathParameters['id']} ${state.uri.query}'),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...baseOverrides(),
          foodRepositoryProvider.overrideWithValue(foods),
          barcodeScannerViewProvider.overrideWithValue(scanner.builder),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('START'));
    await tester.pumpAndSettle();
  }

  testWidgets('a scanned known code opens the detail with origin=barcode', (
    tester,
  ) async {
    await pumpScan(tester);
    expect(find.byKey(const Key('fakeCamera')), findsOneWidget);
    expect(scanner.paused, isFalse);

    scanner.detect('2000000000015');
    await tester.pumpAndSettle();

    expect(foods.barcodeLookups, ['2000000000015']);
    expect(
      find.text(
        'DETAIL food-cookies meal=snack&date=2026-12-07&origin=barcode',
      ),
      findsOneWidget,
    );
  });

  testWidgets('misreads (bad check digit) are ignored and keep scanning', (
    tester,
  ) async {
    await pumpScan(tester);
    scanner.detect('2000000000016');
    await tester.pumpAndSettle();
    expect(foods.barcodeLookups, isEmpty);
    expect(scanner.paused, isFalse);
  });

  testWidgets(
    'unknown code offers creating an own food with the code prefilled',
    (tester) async {
      await pumpScan(tester);
      scanner.detect('7790001234568');
      await tester.pumpAndSettle();

      expect(find.text('No encontramos este producto'), findsOneWidget);
      expect(find.text('Código 7790001234568'), findsOneWidget);
      expect(
        scanner.paused,
        isTrue,
        reason: 'camera paused while showing result',
      );

      await tester.tap(find.byKey(const Key('barcodeCreateFood')));
      await tester.pumpAndSettle();
      expect(
        find.text('NEW meal=snack&date=2026-12-07&barcode=7790001234568'),
        findsOneWidget,
      );
    },
  );

  testWidgets('"scan another" resumes the camera', (tester) async {
    await pumpScan(tester);
    scanner.detect('7790001234568');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('barcodeScanAgain')));
    await tester.pumpAndSettle();
    expect(scanner.paused, isFalse);
    expect(find.byKey(const Key('barcodeManualField')), findsOneWidget);
  });

  testWidgets('manual entry validates length and check digit', (tester) async {
    await pumpScan(tester);
    await tester.enterText(
      find.byKey(const Key('barcodeManualField')),
      '12345',
    );
    await tester.tap(find.byKey(const Key('barcodeManualSubmit')));
    await tester.pump();
    expect(find.text('Ingresá entre 8 y 14 dígitos.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('barcodeManualField')),
      '2000000000016',
    );
    await tester.tap(find.byKey(const Key('barcodeManualSubmit')));
    await tester.pump();
    expect(
      find.text('El código no es válido. Revisá los números.'),
      findsOneWidget,
    );
    expect(foods.barcodeLookups, isEmpty);

    await tester.enterText(
      find.byKey(const Key('barcodeManualField')),
      '200 0000 000015',
    );
    await tester.tap(find.byKey(const Key('barcodeManualSubmit')));
    await tester.pumpAndSettle();
    expect(foods.barcodeLookups, ['2000000000015']);
    expect(find.textContaining('DETAIL food-cookies'), findsOneWidget);
  });

  testWidgets('network failure shows the error and retries the same code', (
    tester,
  ) async {
    foods.barcodeFailure = const AppFailure(kind: FailureKind.network);
    await pumpScan(tester);
    scanner.detect('2000000000015');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('barcodeRetry')), findsOneWidget);

    foods.barcodeFailure = null;
    await tester.tap(find.byKey(const Key('barcodeRetry')));
    await tester.pumpAndSettle();
    expect(foods.barcodeLookups, ['2000000000015', '2000000000015']);
    expect(find.textContaining('DETAIL food-cookies'), findsOneWidget);
  });

  testWidgets('create food form sends the scanned barcode', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/foods/new',
      routes: [
        GoRoute(
          path: '/foods/new',
          builder: (_, _) => const CreateFoodScreen(
            meal: MealType.snack,
            date: '2026-12-07',
            barcode: '7790001234568',
          ),
        ),
        GoRoute(
          path: '/foods/:id',
          builder: (_, state) => Text('DETAIL ${state.uri.query}'),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...baseOverrides(),
          foodRepositoryProvider.overrideWithValue(foods),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('foodBarcode')))
          .initialValue,
      '7790001234568',
    );
    await tester.enterText(
      find.byKey(const Key('foodName')),
      'Alfajor de la etiqueta',
    );
    await tester.enterText(find.byKey(const Key('field_energyKcal')), '420');
    await tester.tap(find.byKey(const Key('saveFood')));
    await tester.pumpAndSettle();

    expect(foods.lastCreated!.barcode, '7790001234568');
    expect(foods.lastCreated!.toJson()['barcode'], '7790001234568');
    expect(find.textContaining('origin=barcode'), findsOneWidget);
  });
}
