import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/common.dart';
import '../data/coach_providers.dart';
import '../domain/coach.dart';

const coachMessageMax = 500;

class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({super.key});

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _locale => apiLocaleFor(Localizations.localeOf(context));

  Future<void> _send([String? text]) async {
    final message = (text ?? _input.text).trim();
    if (message.isEmpty) return;
    if (text == null) _input.clear();
    await ref.read(coachChatProvider.notifier).send(message, locale: _locale);
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _saveProposal(int index, String text) async {
    final l10n = context.l10n;
    try {
      await ref.read(coachRepositoryProvider).addMemory(text);
      ref.read(coachChatProvider.notifier).markProposalHandled(index);
      ref.invalidate(coachSettingsProvider);
      if (mounted) showMessage(context, l10n.coachMemorySaved);
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chat = ref.watch(coachChatProvider);
    final settings = ref.watch(coachSettingsProvider).value;
    final simulated = chat.anySimulated || (settings?.isSimulated ?? false);
    final lastCoach = chat.messages.lastIndexWhere(
      (m) => m.role == ChatRole.coach,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.coachTitle),
        actions: [
          IconButton(
            key: const Key('coachMemory'),
            tooltip: l10n.memoryTitle,
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () => context.push('/coach/memory'),
          ),
          IconButton(
            key: const Key('coachNewChat'),
            tooltip: l10n.coachNewChat,
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: chat.isEmpty || chat.sending
                ? null
                : () => ref.read(coachChatProvider.notifier).reset(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                if (simulated) ...[
                  InfoBanner(
                    key: const Key('coachSimulatedBanner'),
                    icon: Icons.science_outlined,
                    message: l10n.coachSimulated,
                  ),
                  const SizedBox(height: 12),
                ],
                if (chat.isEmpty) ...[
                  Text(
                    l10n.coachIntro,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.coachPrivacy,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (i, s) in [
                        l10n.coachStarterWeek,
                        l10n.coachStarterBreakfast,
                        l10n.coachStarterDinner,
                      ].indexed)
                        ActionChip(
                          key: Key('coachStarter_$i'),
                          label: Text(s),
                          onPressed: chat.sending ? null : () => _send(s),
                        ),
                    ],
                  ),
                ],
                for (final (i, m) in chat.messages.indexed) ...[
                  _MessageView(message: m),
                  if (i == lastCoach && !chat.sending)
                    _Followups(
                      reply: m.reply!,
                      proposalHandled: chat.handledProposals.contains(i),
                      onSuggestion: _send,
                      onSave: (text) => _saveProposal(i, text),
                      onDismiss: () => ref
                          .read(coachChatProvider.notifier)
                          .markProposalHandled(i),
                    ),
                ],
                if (chat.sending)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Row(
                        children: [
                          const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
                          Flexible(child: Text(l10n.coachTyping)),
                        ],
                      ),
                    ),
                  ),
                if (chat.error != null)
                  Card(
                    key: const Key('coachError'),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(failureMessage(l10n, chat.error!)),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              key: const Key('coachRetry'),
                              onPressed: () => ref
                                  .read(coachChatProvider.notifier)
                                  .retry(locale: _locale),
                              child: Text(l10n.coachRetry),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (chat.remainingToday != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        l10n.coachRemaining(chat.remainingToday!),
                        key: const Key('coachRemaining'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('coachInput'),
                          controller: _input,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: coachMessageMax,
                          textInputAction: TextInputAction.send,
                          onSubmitted: chat.sending ? null : (_) => _send(),
                          decoration: InputDecoration(
                            hintText: l10n.coachInputHint,
                            counterText: '',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        key: const Key('coachSend'),
                        tooltip: l10n.coachSend,
                        onPressed: chat.sending ? null : () => _send(),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final reply = message.reply;
    if (reply != null && reply.isSafety) {
      // Fixed referral: informational, never styled as an error.
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Card(
          key: const Key('coachSafetyCard'),
          color: scheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.health_and_safety_outlined,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.coachSafetyTitle,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: scheme.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  reply.reply,
                  style: TextStyle(color: scheme.onSecondaryContainer),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final isUser = message.role == ChatRole.user;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        child: Semantics(
          container: true,
          label: isUser
              ? l10n.coachYouSaid(message.text)
              : l10n.coachSaid(message.text),
          excludeSemantics: true,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isUser
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              message.text,
              style: TextStyle(
                color: isUser ? scheme.onPrimaryContainer : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Followups extends StatelessWidget {
  const _Followups({
    required this.reply,
    required this.proposalHandled,
    required this.onSuggestion,
    required this.onSave,
    required this.onDismiss,
  });

  final CoachReply reply;
  final bool proposalHandled;
  final ValueChanged<String> onSuggestion;
  final ValueChanged<String> onSave;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final proposal = proposalHandled ? null : reply.memoryProposal;
    if (reply.suggestions.isEmpty && proposal == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (proposal != null)
            Card(
              key: const Key('coachMemoryProposal'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.bookmark_add_outlined, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(l10n.coachSaveMemory(proposal))),
                      ],
                    ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      children: [
                        TextButton(
                          key: const Key('coachDismissMemory'),
                          onPressed: onDismiss,
                          child: Text(l10n.coachDismiss),
                        ),
                        TextButton(
                          key: const Key('coachSaveMemory'),
                          onPressed: () => onSave(proposal),
                          child: Text(l10n.memoryAdd),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, s) in reply.suggestions.indexed)
                ActionChip(
                  key: Key('coachSuggestion_$i'),
                  label: Text(s, overflow: TextOverflow.ellipsis),
                  onPressed: () => onSuggestion(s),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
