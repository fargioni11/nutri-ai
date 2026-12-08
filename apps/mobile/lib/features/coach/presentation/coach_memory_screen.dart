import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/common.dart';
import '../data/coach_providers.dart';
import '../domain/coach.dart';

const memoryTextMax = 140;

/// Opt-in memory (ADR-0013): consent dialog to turn on, deletion of every
/// note to turn off, per-note and bulk deletion.
class CoachMemoryScreen extends ConsumerStatefulWidget {
  const CoachMemoryScreen({super.key});

  @override
  ConsumerState<CoachMemoryScreen> createState() => _CoachMemoryScreenState();
}

class _CoachMemoryScreenState extends ConsumerState<CoachMemoryScreen> {
  final _note = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String confirm,
    required Key confirmKey,
  }) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: confirmKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirm),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(context.l10n, e));
    } finally {
      ref.invalidate(coachSettingsProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(bool enable) async {
    final l10n = context.l10n;
    final ok = enable
        ? await _confirm(
            title: l10n.memoryConsentTitle,
            body: l10n.memoryConsentBody,
            confirm: l10n.memoryConsentAccept,
            confirmKey: const Key('memoryConsentAccept'),
          )
        : await _confirm(
            title: l10n.memoryDisableTitle,
            body: l10n.memoryDisableBody,
            confirm: l10n.memoryDisableConfirm,
            confirmKey: const Key('memoryDisableConfirm'),
          );
    if (!ok) return;
    await _run(
      () => ref.read(coachRepositoryProvider).setMemoryEnabled(enable),
    );
  }

  Future<void> _add() async {
    final text = _note.text.trim();
    if (text.length < 2) return;
    await _run(() async {
      await ref.read(coachRepositoryProvider).addMemory(text);
      _note.clear();
    });
  }

  Future<void> _clearAll() async {
    final l10n = context.l10n;
    final ok = await _confirm(
      title: l10n.memoryClearTitle,
      body: l10n.memoryDisableBody,
      confirm: l10n.memoryClearConfirm,
      confirmKey: const Key('memoryClearConfirm'),
    );
    if (ok) await _run(() => ref.read(coachRepositoryProvider).clearMemory());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(coachSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.memoryTitle)),
      body: switch (settings) {
        AsyncValue(:final value?) => _content(context, value),
        AsyncValue(:final error?) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(coachSettingsProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _content(BuildContext context, CoachSettings s) {
    final l10n = context.l10n;
    final full = s.memory.length >= s.memoryMaxItems;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.memoryIntro, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            key: const Key('memorySwitch'),
            title: Text(l10n.memorySwitch),
            value: s.memoryEnabled,
            onChanged: _busy ? null : _toggle,
          ),
        ),
        if (s.memoryEnabled) ...[
          const SizedBox(height: 16),
          SectionTitle(l10n.memoryCount(s.memory.length, s.memoryMaxItems)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('memoryInput'),
                  controller: _note,
                  maxLength: memoryTextMax,
                  enabled: !full && !_busy,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _add(),
                  decoration: InputDecoration(hintText: l10n.memoryAddHint),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton(
                  key: const Key('memoryAdd'),
                  onPressed: full || _busy ? null : _add,
                  child: Text(l10n.memoryAdd),
                ),
              ),
            ],
          ),
          if (s.memory.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(l10n.memoryEmpty),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final (i, note) in s.memory.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      key: Key('memoryNote_${note.id}'),
                      title: Text(note.text),
                      trailing: IconButton(
                        key: Key('memoryDelete_${note.id}'),
                        tooltip: l10n.memoryDelete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () => ref
                                    .read(coachRepositoryProvider)
                                    .removeMemory(note.id),
                              ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (s.memory.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('memoryClearAll'),
                onPressed: _busy ? null : _clearAll,
                child: Text(l10n.memoryClearAll),
              ),
            ),
        ],
        const SizedBox(height: 16),
        Text(
          l10n.memoryUsage(s.usedToday, s.dailyLimit),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
