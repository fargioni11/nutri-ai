import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/auth/presentation/auth_controller.dart';
import 'package:nutri_ai/features/coach/data/coach_providers.dart';
import 'package:nutri_ai/features/coach/domain/coach.dart';
import 'package:nutri_ai/features/coach/domain/coach_repository.dart';
import 'package:nutri_ai/features/coach/presentation/coach_memory_screen.dart';
import 'package:nutri_ai/features/coach/presentation/coach_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

class FakeCoachRepository implements CoachRepository {
  final sent = <(String, List<ChatMessage>, String?)>[];
  final List<CoachReply Function(String message)> replies = [];
  Object? failNext;
  var memoryEnabled = false;
  final memory = <MemoryNote>[];
  final added = <String>[];
  Object? addError;
  var clearCalls = 0;

  CoachReply reply(String text) => CoachReply(
    isSafety: false,
    reply: 'Respuesta a: $text',
    suggestions: const ['Ideas de cena', '¿Cómo viene mi semana?'],
    isSimulated: true,
    remainingToday: 17,
  );

  @override
  Future<CoachReply> send(
    String message, {
    List<ChatMessage> history = const [],
    String? locale,
  }) async {
    sent.add((message, List.of(history), locale));
    if (failNext != null) {
      final e = failNext!;
      failNext = null;
      throw e;
    }
    return replies.isNotEmpty ? replies.removeAt(0)(message) : reply(message);
  }

  CoachSettings _settings() => CoachSettings(
    memoryEnabled: memoryEnabled,
    memory: List.of(memory),
    memoryMaxItems: 20,
    dailyLimit: 20,
    usedToday: 3,
    isSimulated: true,
  );

  @override
  Future<CoachSettings> settings() async => _settings();

  @override
  Future<CoachSettings> setMemoryEnabled(bool enabled) async {
    memoryEnabled = enabled;
    if (!enabled) memory.clear();
    return _settings();
  }

  @override
  Future<MemoryNote> addMemory(String text) async {
    if (addError != null) throw addError!;
    added.add(text);
    final note = MemoryNote(id: 'm${memory.length + 1}', text: text);
    memory.add(note);
    return note;
  }

  @override
  Future<void> removeMemory(String id) async =>
      memory.removeWhere((m) => m.id == id);

  @override
  Future<void> clearMemory() async {
    clearCalls++;
    memory.clear();
  }
}

/// Scrolls the chat list (not the text field) until [finder] is built, then
/// lets the scroll momentum settle so a tap lands where the widget is.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  late FakeCoachRepository repo;

  setUp(() => repo = FakeCoachRepository());

  Future<void> pumpCoach(WidgetTester tester, {double textScale = 1}) async {
    await pumpScreen(
      tester,
      const CoachScreen(),
      overrides: [coachRepositoryProvider.overrideWithValue(repo)],
      textScale: textScale,
    );
    await tester.pumpAndSettle();
  }

  group('CoachScreen', () {
    testWidgets('empty state explains limits; a starter sends and replies', (
      tester,
    ) async {
      await pumpCoach(tester);
      expect(
        find.textContaining('No soy un profesional de la salud'),
        findsOneWidget,
      );
      expect(find.textContaining('no se guardan'), findsOneWidget);
      // Demo mode is visible before the first reply (from settings).
      expect(find.byKey(const Key('coachSimulatedBanner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('coachStarter_0')));
      await tester.pumpAndSettle();
      expect(repo.sent.single.$1, '¿Cómo viene mi semana?');
      expect(repo.sent.single.$3, 'es-AR');
      expect(find.text('Respuesta a: ¿Cómo viene mi semana?'), findsOneWidget);
      expect(find.text('Te quedan 17 mensajes hoy'), findsOneWidget);
      expect(find.byKey(const Key('coachStarter_0')), findsNothing);
    });

    testWidgets('typed messages carry the previous turns as history', (
      tester,
    ) async {
      await pumpCoach(tester);
      await tester.enterText(find.byKey(const Key('coachInput')), 'hola');
      await tester.tap(find.byKey(const Key('coachSend')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coachSuggestion_0')));
      await tester.pumpAndSettle();
      expect(repo.sent.map((s) => s.$1), ['hola', 'Ideas de cena']);
      final history = repo.sent.last.$2;
      expect(history.map((m) => m.role), [ChatRole.user, ChatRole.coach]);
      expect(history.first.text, 'hola');
      // The input was cleared after sending.
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('coachInput')))
            .controller!
            .text,
        isEmpty,
      );
    });

    testWidgets('a referral is shown as information, never as an error', (
      tester,
    ) async {
      repo.replies.add(
        (_) => const CoachReply(
          isSafety: true,
          category: SafetyCategory.eatingDisorder,
          reply: 'Gracias por compartirlo. Un profesional puede ayudarte.',
        ),
      );
      await pumpCoach(tester);
      await tester.enterText(find.byKey(const Key('coachInput')), 'x');
      await tester.tap(find.byKey(const Key('coachSend')));
      await tester.pumpAndSettle();
      final card = tester.widget<Card>(
        find.byKey(const Key('coachSafetyCard')),
      );
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('coachSafetyCard'))),
      ).colorScheme;
      expect(card.color, scheme.secondaryContainer);
      expect(card.color, isNot(scheme.error));
      expect(card.color, isNot(scheme.errorContainer));
      expect(find.text('Esto es importante'), findsOneWidget);
      // Referrals carry no suggestions and no remaining counter.
      expect(find.byKey(const Key('coachSuggestion_0')), findsNothing);
      expect(find.byKey(const Key('coachRemaining')), findsNothing);
    });

    testWidgets('a memory proposal is saved only when accepted', (
      tester,
    ) async {
      repo.replies.addAll([
        (m) => CoachReply(
          isSafety: false,
          reply: 'Anotado',
          memoryProposal: 'Es vegetariana',
          isSimulated: true,
          remainingToday: 18,
        ),
        (m) => CoachReply(
          isSafety: false,
          reply: 'Otra',
          memoryProposal: 'Entrena a la mañana',
          isSimulated: true,
          remainingToday: 17,
        ),
      ]);
      await pumpCoach(tester);
      await tester.enterText(
        find.byKey(const Key('coachInput')),
        'Soy vegetariana',
      );
      await tester.tap(find.byKey(const Key('coachSend')));
      await tester.pumpAndSettle();
      expect(repo.added, isEmpty);
      expect(
        find.text('Guardar en la memoria: «Es vegetariana»'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('coachSaveMemory')));
      await tester.pumpAndSettle();
      expect(repo.added, ['Es vegetariana']);
      expect(find.text('Guardado en la memoria del coach'), findsOneWidget);
      expect(find.byKey(const Key('coachMemoryProposal')), findsNothing);
      // The confirmation snack bar sits over the input row until it hides.
      ScaffoldMessenger.of(tester.element(find.byType(CoachScreen)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('coachInput')),
        'Entreno temprano',
      );
      await tester.tap(find.byKey(const Key('coachSend')));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('coachDismissMemory')));
      await tester.tap(find.byKey(const Key('coachDismissMemory')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('coachMemoryProposal')), findsNothing);
      expect(repo.added, ['Es vegetariana']);
    });

    testWidgets(
      'a failed send can be retried without duplicating the message',
      (tester) async {
        repo.failNext = const AppFailure(
          kind: FailureKind.unknown,
          status: 429,
          code: 'COACH_DAILY_LIMIT',
        );
        await pumpCoach(tester);
        await tester.enterText(find.byKey(const Key('coachInput')), 'hola');
        await tester.tap(find.byKey(const Key('coachSend')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('límite de mensajes del coach'),
          findsOneWidget,
        );
        expect(find.text('hola'), findsNothing); // taken back

        await tester.tap(find.byKey(const Key('coachRetry')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('coachError')), findsNothing);
        expect(find.text('Respuesta a: hola'), findsOneWidget);
        expect(repo.sent.last.$2, isEmpty); // no duplicated turn in history
      },
    );

    testWidgets('new conversation clears everything', (tester) async {
      await pumpCoach(tester);
      await tester.tap(find.byKey(const Key('coachStarter_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coachNewChat')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Respuesta a'), findsNothing);
      expect(find.byKey(const Key('coachStarter_0')), findsOneWidget);
    });

    testWidgets('large text with long suggestions and proposals fits', (
      tester,
    ) async {
      repo.replies.add(
        (_) => CoachReply(
          isSafety: false,
          reply: 'Una respuesta bastante larga para revisar el ajuste. ' * 4,
          suggestions: ['Una sugerencia muy larga para ver el corte ' * 2],
          memoryProposal: 'Prefiere desayunos salados y entrena por la mañana',
          isSimulated: true,
          remainingToday: 1,
        ),
      );
      await pumpCoach(tester, textScale: 1.5);
      await scrollTo(tester, find.byKey(const Key('coachStarter_2')));
      await tester.tap(find.byKey(const Key('coachStarter_2')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Te queda 1 mensaje hoy'), findsOneWidget);
    });
  });

  testWidgets('the conversation is cleared when the session ends', (
    tester,
  ) async {
    final auth = FakeAuthRepository(user: testUser);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        ...baseOverrides(),
        authRepositoryProvider.overrideWithValue(auth),
        coachRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    container.listen(coachChatProvider, (_, _) {});
    for (var i = 0; i < 5; i++) {
      await tester.pump(Duration.zero);
    }
    await container.read(coachChatProvider.notifier).send('hola');
    expect(container.read(coachChatProvider).messages, hasLength(2));
    await container.read(authControllerProvider.notifier).logout();
    for (var i = 0; i < 5; i++) {
      await tester.pump(Duration.zero);
    }
    expect(container.read(coachChatProvider).messages, isEmpty);
  });

  group('CoachMemoryScreen', () {
    Future<void> pumpMemory(WidgetTester tester) async {
      await pumpScreen(
        tester,
        const CoachMemoryScreen(),
        overrides: [coachRepositoryProvider.overrideWithValue(repo)],
      );
      await tester.pumpAndSettle();
    }

    bool switchOn(WidgetTester tester) => tester
        .widget<SwitchListTile>(find.byKey(const Key('memorySwitch')))
        .value;

    testWidgets('turning memory on requires explicit consent', (tester) async {
      await pumpMemory(tester);
      expect(switchOn(tester), isFalse);
      expect(find.byKey(const Key('memoryInput')), findsNothing);

      await tester.tap(find.byKey(const Key('memorySwitch')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No guardamos datos de salud'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(repo.memoryEnabled, isFalse);

      await tester.tap(find.byKey(const Key('memorySwitch')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('memoryConsentAccept')));
      await tester.pumpAndSettle();
      expect(repo.memoryEnabled, isTrue);
      expect(switchOn(tester), isTrue);
      expect(
        find.text('Usaste 3 de 20 mensajes en las últimas 24 horas.'),
        findsOneWidget,
      );
    });

    testWidgets('adds, rejects health data, deletes and clears notes', (
      tester,
    ) async {
      repo.memoryEnabled = true;
      await pumpMemory(tester);
      await tester.enterText(
        find.byKey(const Key('memoryInput')),
        'Me gusta el mate',
      );
      await tester.tap(find.byKey(const Key('memoryAdd')));
      await tester.pumpAndSettle();
      expect(find.text('Me gusta el mate'), findsOneWidget);
      expect(find.text('1 de 20 notas'), findsOneWidget);

      repo.addError = const AppFailure(
        kind: FailureKind.validation,
        status: 422,
        code: 'MEMORY_SENSITIVE',
      );
      await tester.enterText(
        find.byKey(const Key('memoryInput')),
        'Soy celíaca',
      );
      await tester.tap(find.byKey(const Key('memoryAdd')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No guardamos datos de salud'),
        findsOneWidget,
      );
      repo.addError = null;

      await tester.tap(find.byKey(const Key('memoryDelete_m1')));
      await tester.pumpAndSettle();
      expect(find.text('Me gusta el mate'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('memoryInput')),
        'Entreno a la tarde',
      );
      await tester.tap(find.byKey(const Key('memoryAdd')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('memoryClearAll')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('memoryClearConfirm')));
      await tester.pumpAndSettle();
      expect(repo.clearCalls, 1);
      expect(find.text('Todavía no hay notas.'), findsOneWidget);
    });

    testWidgets('turning memory off warns that every note is deleted', (
      tester,
    ) async {
      repo
        ..memoryEnabled = true
        ..memory.add(const MemoryNote(id: 'm1', text: 'Me gusta el mate'));
      await pumpMemory(tester);
      await tester.tap(find.byKey(const Key('memorySwitch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Se borran todas las notas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('memoryDisableConfirm')));
      await tester.pumpAndSettle();
      expect(repo.memoryEnabled, isFalse);
      expect(repo.memory, isEmpty);
      expect(find.text('Me gusta el mate'), findsNothing);
    });
  });
}
