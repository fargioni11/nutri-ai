import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/theme/app_theme.dart';
import 'package:nutri_ai/features/ai/data/ai_providers.dart';
import 'package:nutri_ai/features/ai/data/photo_picker.dart';
import 'package:nutri_ai/features/ai/data/speech_recognizer.dart';
import 'package:nutri_ai/features/ai/domain/ai_models.dart';
import 'package:nutri_ai/features/ai/domain/ai_repository.dart';
import 'package:nutri_ai/features/ai/presentation/ai_log_screen.dart';
import 'package:nutri_ai/features/diary/data/diary_providers.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/diary/presentation/diary_providers.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/l10n/app_localizations.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

FoodDetail _food(String id, String name, num kcal) => FoodDetail(
  id: id,
  name: name,
  source: demoSource,
  energyKcalPer100g: kcal,
  nutrientsPer100g: Nutrients(energyKcal: kcal),
  portions: const [],
);

final rice = _food('f-rice', 'Arroz blanco cocido', 130);
final riceBrown = _food('f-rice-brown', 'Arroz integral cocido', 123);
final chicken = _food('f-chicken', 'Pechuga de pollo a la plancha', 165);

FoodSummary _summary(FoodDetail f) => FoodSummary(
  id: f.id,
  name: f.name,
  source: f.source,
  energyKcalPer100g: f.energyKcalPer100g,
);

MealAnalysis analysisFixture({bool simulated = true}) => MealAnalysis(
  analysisId: 'a1',
  provider: 'mock',
  isSimulated: simulated,
  warnings: const ['POSSIBLE_HIDDEN_FAT'],
  candidates: [
    AiCandidate(
      label: 'arroz',
      preparation: 'hervido',
      confidence: AiConfidence.medium,
      portionGrams: const PortionRange(min: 120, max: 220, suggested: 160),
      matches: [_summary(rice), _summary(riceBrown)],
    ),
    AiCandidate(
      label: 'pollo',
      confidence: AiConfidence.high,
      portionGrams: const PortionRange(min: 100, max: 180, suggested: 130),
      matches: [_summary(chicken)],
    ),
    const AiCandidate(
      label: 'chimichurri',
      confidence: AiConfidence.low,
      portionGrams: PortionRange(min: 5, max: 20, suggested: 10),
      matches: [],
    ),
  ],
);

class FakeAiRepository implements AiRepository {
  FakeAiRepository({MealAnalysis? result, this.failure})
    : result = result ?? analysisFixture();

  final MealAnalysis result;
  final Object? failure;
  final texts = <String>[];
  final images = <(Uint8List, String)>[];

  @override
  Future<MealAnalysis> analyzeText(String text) async {
    texts.add(text);
    if (failure != null) throw failure!;
    return result;
  }

  @override
  Future<MealAnalysis> analyzeImage(
    Uint8List bytes, {
    required String filename,
  }) async {
    images.add((bytes, filename));
    if (failure != null) throw failure!;
    return result;
  }
}

/// Scripted OS recognizer: tests push partial/final results by hand.
class FakeSpeechRecognizer implements SpeechRecognizer {
  FakeSpeechRecognizer({this.available = true});

  final bool available;
  final languages = <String>[];
  var stopCalls = 0;
  var cancelCalls = 0;
  void Function(String text, {required bool isFinal})? _onResult;
  void Function({String? error})? _onDone;

  bool get listening => _onResult != null;

  @override
  Future<bool> initialize() async => available;

  @override
  Future<void> listen({
    required String languageCode,
    required void Function(String text, {required bool isFinal}) onResult,
    required void Function({String? error}) onDone,
  }) async {
    languages.add(languageCode);
    _onResult = onResult;
    _onDone = onDone;
  }

  void say(String words, {bool isFinal = false}) {
    _onResult?.call(words, isFinal: isFinal);
    if (isFinal) finish();
  }

  void finish({String? error}) {
    final done = _onDone;
    _onResult = null;
    _onDone = null;
    done?.call(error: error);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    finish();
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    _onResult = null;
    _onDone = null;
  }
}

/// Fails the first add for [failFoodId] with a network error.
class FlakyDiaryRepository extends FakeDiaryRepository {
  FlakyDiaryRepository({required super.foods, required this.failFoodId});

  final String failFoodId;
  var _failed = false;

  @override
  Future<WriteResult<DiaryEntry>> addEntry(NewDiaryEntry entry) {
    if (entry.foodId == failFoodId && !_failed) {
      _failed = true;
      added.add(entry);
      throw const AppFailure(kind: FailureKind.server, status: 500);
    }
    return super.addEntry(entry);
  }
}

void main() {
  late FakeDiaryRepository diary;
  late FakeAiRepository ai;
  late int ids;

  setUp(() {
    diary = FakeDiaryRepository(foods: [rice, riceBrown, chicken]);
    ai = FakeAiRepository();
    ids = 0;
  });

  Future<void> pumpAiLog(
    WidgetTester tester, {
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/ai/log',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('HOME')),
        GoRoute(
          path: '/ai/log',
          builder: (_, _) =>
              const AiLogScreen(meal: MealType.lunch, date: '2026-12-07'),
        ),
        GoRoute(
          path: '/foods/search',
          builder: (_, state) => Text('SEARCH ${state.uri.query}'),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...baseOverrides(),
          aiRepositoryProvider.overrideWithValue(ai),
          diaryRepositoryProvider.overrideWithValue(diary),
          clientIdGeneratorProvider.overrideWithValue(() => 'cid-${++ids}'),
          ...overrides,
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
  }

  Future<void> analyze(
    WidgetTester tester, [
    String text = 'arroz con pollo',
  ]) async {
    await tester.enterText(find.byKey(const Key('aiTextField')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('aiAnalyze')));
    await tester.pumpAndSettle();
  }

  testWidgets('analyze button is disabled until there is text', (tester) async {
    await pumpAiLog(tester);
    final button = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('aiAnalyze')),
    );
    expect(button.onPressed, isNull);
    expect(find.byKey(const Key('aiConfirm')), findsNothing);
  });

  testWidgets(
    'text analysis shows simulated banner, warning, ranges and matches',
    (tester) async {
      await pumpAiLog(tester);
      await analyze(tester);

      expect(ai.texts, ['arroz con pollo']);
      expect(find.byKey(const Key('aiSimulatedBanner')), findsOneWidget);
      expect(find.text('Resultado simulado'), findsOneWidget);
      expect(
        find.byKey(const Key('aiWarning_POSSIBLE_HIDDEN_FAT')),
        findsOneWidget,
      );
      expect(find.text('arroz (hervido)'), findsOneWidget);
      expect(
        find.text('Confianza media · Estimado: 120–220 g'),
        findsOneWidget,
      );
      // Defaults: first match, suggested grams.
      expect(
        find.text('Arroz blanco cocido · 130 kcal / 100 g'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('candidateGrams_0')))
            .controller!
            .text,
        '160',
      );
      // Unmatched candidate offers manual search and is not counted.
      expect(
        find.text('No encontramos este alimento en la base.'),
        findsOneWidget,
      );
      expect(find.text('Registrar 2 ítems'), findsOneWidget);
    },
  );

  testWidgets('real provider result has no simulated banner', (tester) async {
    ai = FakeAiRepository(result: analysisFixture(simulated: false));
    await pumpAiLog(tester);
    await analyze(tester);
    expect(find.byKey(const Key('aiSimulatedBanner')), findsNothing);
  });

  testWidgets(
    'confirm logs each chosen item in grams with origin ai_text, then goes home',
    (tester) async {
      await pumpAiLog(tester);
      await analyze(tester);

      // Pick the second rice match and adjust grams.
      await tester.tap(find.byKey(const Key('candidateMatch_0')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('Arroz integral cocido · 123 kcal / 100 g').last,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('candidateGrams_0')),
        '180,5',
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('aiConfirm')));
      await tester.pumpAndSettle();

      expect(diary.added, hasLength(2));
      final first = diary.added[0];
      expect(first.foodId, 'f-rice-brown');
      expect((first.amount as GramsAmount).grams, 180.5);
      expect(first.origin, EntryOrigin.aiText);
      expect(first.mealType, MealType.lunch);
      expect(first.date, '2026-12-07');
      expect(diary.added[1].foodId, 'f-chicken');
      expect((diary.added[1].amount as GramsAmount).grams, 130);
      expect(find.text('HOME'), findsOneWidget);
    },
  );

  testWidgets('unchecking an item excludes it; invalid grams block confirm', (
    tester,
  ) async {
    await pumpAiLog(tester);
    await analyze(tester);

    await tester.tap(find.byKey(const Key('candidateInclude_1')));
    await tester.pump();
    expect(find.text('Registrar 1 ítem'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('candidateGrams_0')), '0');
    await tester.pump();
    expect(find.text('Ingresá entre 1 y 5000 g'), findsOneWidget);
    final confirm = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('aiConfirm')),
    );
    expect(confirm.onPressed, isNull);

    await tester.enterText(find.byKey(const Key('candidateGrams_0')), '150');
    await tester.pump();
    await tester.tap(find.byKey(const Key('aiConfirm')));
    await tester.pumpAndSettle();
    expect(diary.added.map((e) => e.foodId), ['f-rice']);
  });

  testWidgets('manual search keeps meal and date', (tester) async {
    await pumpAiLog(tester);
    await analyze(tester);
    await tester.tap(find.byKey(const Key('candidateSearch_2')));
    await tester.pumpAndSettle();
    expect(find.text('SEARCH meal=lunch&date=2026-12-07'), findsOneWidget);
  });

  testWidgets('photo analysis uploads the picked image and uses ai_photo', (
    tester,
  ) async {
    final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
    await pumpAiLog(
      tester,
      overrides: [
        photoPickerProvider.overrideWithValue(
          (source) async => source == PhotoSource.camera
              ? PickedPhoto(bytes: bytes, filename: 'plate.jpg')
              : null,
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('aiCamera')));
    await tester.pumpAndSettle();

    expect(ai.images.single.$2, 'plate.jpg');
    expect(ai.images.single.$1, bytes);
    await tester.tap(find.byKey(const Key('aiConfirm')));
    await tester.pumpAndSettle();
    expect(diary.added.every((e) => e.origin == EntryOrigin.aiPhoto), isTrue);
  });

  testWidgets('cancelled photo picker does nothing', (tester) async {
    await pumpAiLog(
      tester,
      overrides: [photoPickerProvider.overrideWithValue((_) async => null)],
    );
    await tester.tap(find.byKey(const Key('aiGallery')));
    await tester.pumpAndSettle();
    expect(ai.images, isEmpty);
  });

  testWidgets('daily limit error is explained and manual logging suggested', (
    tester,
  ) async {
    ai = FakeAiRepository(
      failure: const AppFailure(
        kind: FailureKind.unknown,
        status: 429,
        code: 'AI_DAILY_LIMIT',
      ),
    );
    await pumpAiLog(tester);
    await analyze(tester);
    expect(
      find.text(
        'Llegaste al límite diario de análisis con IA. Podés seguir registrando manualmente.',
      ),
      findsOneWidget,
    );
    expect(diary.added, isEmpty);
  });

  testWidgets(
    'partial failure keeps pending items and retries with same clientId',
    (tester) async {
      diary = FlakyDiaryRepository(
        foods: [rice, riceBrown, chicken],
        failFoodId: 'f-chicken',
      );
      await pumpAiLog(tester);
      await analyze(tester);

      await tester.tap(find.byKey(const Key('aiConfirm')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Se registraron 1 de 2. Revisá los pendientes y volvé a intentar.',
        ),
        findsOneWidget,
      );
      expect(find.text('HOME'), findsNothing);
      expect(find.text('Registrar 1 ítem'), findsOneWidget);

      await tester.tap(find.byKey(const Key('aiConfirm')));
      await tester.pumpAndSettle();
      final chickenAdds = diary.added.where((e) => e.foodId == 'f-chicken');
      expect(chickenAdds, hasLength(2));
      expect(chickenAdds.map((e) => e.clientId).toSet(), hasLength(1));
      expect(diary.added.where((e) => e.foodId == 'f-rice'), hasLength(1));
      expect(find.text('HOME'), findsOneWidget);
    },
  );

  group('voice dictation', () {
    late FakeSpeechRecognizer speech;

    setUp(() => speech = FakeSpeechRecognizer());

    Future<void> pumpWithSpeech(WidgetTester tester) => pumpAiLog(
      tester,
      overrides: [speechRecognizerProvider.overrideWithValue(speech)],
    );

    String fieldText(WidgetTester tester) => tester
        .widget<TextField>(find.byKey(const Key('aiTextField')))
        .controller!
        .text;

    testWidgets('transcript fills the text field for review; nothing is sent '
        'until the user taps Analyze', (tester) async {
      await pumpWithSpeech(tester);
      expect(
        find.textContaining('Nutri AI sólo recibe el texto'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      expect(speech.languages, ['es']);
      expect(find.textContaining('Escuchando'), findsWidgets);

      speech.say('arroz con');
      await tester.pump();
      expect(fieldText(tester), 'arroz con');
      // Analyze is disabled while listening (partial transcript).
      expect(
        tester
            .widget<ButtonStyleButton>(find.byKey(const Key('aiAnalyze')))
            .onPressed,
        isNull,
      );

      speech.say('arroz con pollo', isFinal: true);
      await tester.pump();
      expect(fieldText(tester), 'arroz con pollo');
      expect(ai.texts, isEmpty, reason: 'no auto-submit');

      await tester.tap(find.byKey(const Key('aiAnalyze')));
      await tester.pumpAndSettle();
      expect(ai.texts, ['arroz con pollo']);

      await tester.tap(find.byKey(const Key('aiConfirm')));
      await tester.pumpAndSettle();
      expect(diary.added.every((e) => e.origin == EntryOrigin.aiText), isTrue);
    });

    testWidgets('dictation appends to typed text and the mic stops it', (
      tester,
    ) async {
      await pumpWithSpeech(tester);
      await tester.enterText(find.byKey(const Key('aiTextField')), 'ensalada');
      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      speech.say('y un huevo');
      await tester.pump();
      expect(fieldText(tester), 'ensalada y un huevo');

      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      expect(speech.stopCalls, 1);
      expect(speech.listening, isFalse);
      expect(find.textContaining('Escuchando'), findsNothing);
    });

    testWidgets('transcript is capped at the API limit', (tester) async {
      await pumpWithSpeech(tester);
      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      speech.say('a' * 600, isFinal: true);
      await tester.pump();
      expect(fieldText(tester).length, aiMaxTextLength);
    });

    testWidgets('denied permission explains how to continue', (tester) async {
      speech = FakeSpeechRecognizer(available: false);
      await pumpWithSpeech(tester);
      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      expect(
        find.textContaining('No pudimos usar el micrófono'),
        findsOneWidget,
      );
      expect(speech.languages, isEmpty);
    });

    testWidgets('silence is not an error; real errors are reported', (
      tester,
    ) async {
      await pumpWithSpeech(tester);
      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      speech.finish(error: 'error_no_match');
      await tester.pump();
      expect(find.textContaining('El dictado se interrumpió'), findsNothing);

      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      speech.finish(error: 'error_network');
      await tester.pump();
      expect(find.textContaining('El dictado se interrumpió'), findsOneWidget);
    });

    testWidgets('leaving the screen cancels an active session', (tester) async {
      await pumpWithSpeech(tester);
      await tester.tap(find.byKey(const Key('aiVoice')));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(speech.cancelCalls, 1);
    });
  });
}
