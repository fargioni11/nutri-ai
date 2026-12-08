import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/coach.dart';
import '../domain/coach_repository.dart';
import 'remote_coach_repository.dart';

final coachRepositoryProvider = Provider<CoachRepository>(
  (ref) => RemoteCoachRepository(ref.watch(apiClientProvider)),
);

final coachSettingsProvider = FutureProvider.autoDispose<CoachSettings>(
  (ref) => ref.watch(coachRepositoryProvider).settings(),
);

class CoachChatState {
  const CoachChatState({
    this.messages = const [],
    this.sending = false,
    this.error,
    this.failedText,
    this.remainingToday,
    this.handledProposals = const {},
  });

  final List<ChatMessage> messages;
  final bool sending;

  /// Error of the last send; [failedText] can be retried.
  final Object? error;
  final String? failedText;
  final int? remainingToday;

  /// Indexes of coach messages whose memory proposal was saved or dismissed.
  final Set<int> handledProposals;

  bool get isEmpty => messages.isEmpty;

  /// True when any coach reply so far came from a simulated provider.
  bool get anySimulated => messages.any(
    (m) => m.reply != null && !m.reply!.isSafety && m.reply!.isSimulated,
  );

  CoachChatState copyWith({
    List<ChatMessage>? messages,
    bool? sending,
    Object? Function()? error,
    String? Function()? failedText,
    int? remainingToday,
    Set<int>? handledProposals,
  }) => CoachChatState(
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    error: error != null ? error() : this.error,
    failedText: failedText != null ? failedText() : this.failedText,
    remainingToday: remainingToday ?? this.remainingToday,
    handledProposals: handledProposals ?? this.handledProposals,
  );
}

/// The conversation lives only in memory (ADR-0013): never on disk, never on
/// the server, and it is cleared when the signed-in person changes.
class CoachChatController extends Notifier<CoachChatState> {
  @override
  CoachChatState build() {
    ref.watch(
      authControllerProvider.select(
        (s) => s is AuthSignedIn ? s.user.id : null,
      ),
    );
    return const CoachChatState();
  }

  Future<void> send(String text, {String? locale}) async {
    final message = text.trim();
    if (message.isEmpty || state.sending) return;
    final history = state.messages;
    state = state.copyWith(
      messages: [...history, ChatMessage.user(message)],
      sending: true,
      error: () => null,
      failedText: () => null,
    );
    try {
      final reply = await ref
          .read(coachRepositoryProvider)
          .send(message, history: history, locale: locale);
      if (!ref.mounted) return;
      state = state.copyWith(
        messages: [...state.messages, ChatMessage.coach(reply)],
        sending: false,
        remainingToday: reply.remainingToday,
      );
    } catch (e) {
      if (!ref.mounted) return;
      // The unanswered message is taken back so a retry does not duplicate it.
      state = state.copyWith(
        messages: history,
        sending: false,
        error: () => e,
        failedText: () => message,
      );
    }
  }

  Future<void> retry({String? locale}) async {
    final text = state.failedText;
    if (text != null) await send(text, locale: locale);
  }

  void markProposalHandled(int index) => state = state.copyWith(
    handledProposals: {...state.handledProposals, index},
  );

  void reset() => state = const CoachChatState();
}

final coachChatProvider = NotifierProvider<CoachChatController, CoachChatState>(
  CoachChatController.new,
);
