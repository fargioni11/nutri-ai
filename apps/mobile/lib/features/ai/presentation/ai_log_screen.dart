import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../diary/domain/diary_models.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../foods/domain/food.dart';
import '../../foods/presentation/widgets/source_badge.dart';
import '../data/ai_providers.dart';
import '../data/photo_picker.dart';
import '../data/speech_recognizer.dart';
import '../domain/ai_models.dart';

/// Matches the backend limits (`text` ≤ 500 chars, grams ≤ 5000).
const aiMaxTextLength = 500;
const _minGrams = 1;
const _maxGrams = 5000;

/// "Log with AI": the model only suggests; the user picks the catalog food,
/// adjusts grams and confirms. Nutrients always come from the matched food.
class AiLogScreen extends ConsumerStatefulWidget {
  const AiLogScreen({super.key, required this.meal, required this.date});

  final MealType meal;
  final String date;

  @override
  ConsumerState<AiLogScreen> createState() => _AiLogScreenState();
}

/// Per-candidate editable state.
class _Selection {
  _Selection(AiCandidate candidate)
    : include = candidate.matches.isNotEmpty,
      food = candidate.matches.isEmpty ? null : candidate.matches.first,
      grams = TextEditingController(
        text: candidate.portionGrams.suggested.round().toString(),
      );

  bool include;
  FoodSummary? food;
  final TextEditingController grams;

  /// Kept across retries so a repeated POST stays idempotent.
  String? clientId;
  bool logged = false;

  num? get parsedGrams {
    final value = num.tryParse(grams.text.trim().replaceAll(',', '.'));
    if (value == null || value < _minGrams || value > _maxGrams) return null;
    return value;
  }
}

class _AiLogScreenState extends ConsumerState<AiLogScreen> {
  final _text = TextEditingController();
  MealAnalysis? _analysis;
  List<_Selection> _selections = const [];
  EntryOrigin _origin = EntryOrigin.aiText;

  /// Last request, so "retry" repeats it (text or the same photo).
  (EntryOrigin, Future<MealAnalysis> Function())? _lastRequest;
  Object? _error;
  var _analyzing = false;
  var _saving = false;

  /// Voice dictation state; the transcript goes into [_text] for review.
  var _listening = false;
  SpeechRecognizer? _recognizer;
  String _textBeforeDictation = '';

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    if (_listening) _recognizer?.cancel();
    _text.dispose();
    _disposeSelections();
    super.dispose();
  }

  void _disposeSelections() {
    for (final s in _selections) {
      s.grams.dispose();
    }
  }

  String get _queryParams => 'meal=${widget.meal.name}&date=${widget.date}';

  Future<void> _run(
    EntryOrigin origin,
    Future<MealAnalysis> Function() call,
  ) async {
    FocusScope.of(context).unfocus();
    _lastRequest = (origin, call);
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final analysis = await call();
      if (!mounted) return;
      setState(() {
        _disposeSelections();
        _analysis = analysis;
        _origin = origin;
        _selections = [for (final c in analysis.candidates) _Selection(c)];
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _toggleVoice() async {
    final SpeechRecognizer recognizer =
        _recognizer ?? ref.read<SpeechRecognizer>(speechRecognizerProvider);
    _recognizer = recognizer;
    if (_listening) {
      await recognizer.stop();
      return;
    }
    final l10n = context.l10n;
    final languageCode = Localizations.localeOf(context).languageCode;
    if (!await recognizer.initialize()) {
      if (mounted) showMessage(context, l10n.aiVoiceUnavailable);
      return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    final before = _text.text.trimRight();
    setState(() {
      _listening = true;
      _textBeforeDictation = before.isEmpty ? '' : '$before ';
    });
    try {
      await recognizer.listen(
        languageCode: languageCode,
        onResult: (words, {required isFinal}) {
          if (!mounted || !_listening) return;
          var text = '$_textBeforeDictation$words';
          if (text.length > aiMaxTextLength) {
            text = text.substring(0, aiMaxTextLength);
          }
          _text.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        },
        onDone: ({error}) {
          if (!mounted) return;
          setState(() => _listening = false);
          // "No match" just means silence; only real failures are reported.
          if (error != null &&
              error != 'error_no_match' &&
              error != 'error_speech_timeout') {
            showMessage(context, l10n.aiVoiceError);
          }
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _listening = false);
      showMessage(context, l10n.aiVoiceError);
    }
  }

  void _analyzeText() {
    final text = _text.text.trim();
    if (text.isEmpty || _analyzing || _listening) return;
    _run(
      EntryOrigin.aiText,
      () => ref.read(aiRepositoryProvider).analyzeText(text),
    );
  }

  Future<void> _analyzePhoto(PhotoSource source) async {
    if (_analyzing) return;
    final l10n = context.l10n;
    PickedPhoto? photo;
    try {
      photo = await ref.read(photoPickerProvider)(source);
    } catch (_) {
      if (mounted) showMessage(context, l10n.aiPhotoUnavailable);
      return;
    }
    if (photo == null || !mounted) return;
    final picked = photo;
    await _run(
      EntryOrigin.aiPhoto,
      () => ref
          .read(aiRepositoryProvider)
          .analyzeImage(picked.bytes, filename: picked.filename),
    );
  }

  List<_Selection> get _pending => [
    for (final s in _selections)
      if (s.include && !s.logged && s.food != null) s,
  ];

  bool get _canConfirm =>
      !_saving &&
      _pending.isNotEmpty &&
      _pending.every((s) => s.parsedGrams != null);

  Future<void> _confirm() async {
    if (!_canConfirm) return;
    final l10n = context.l10n;
    final actions = ref.read(diaryActionsProvider);
    final pending = _pending;
    setState(() => _saving = true);
    var done = 0;
    var queued = false;
    Object? lastError;
    for (final s in pending) {
      s.clientId ??= actions.newClientId();
      try {
        final result = await actions.addEntry(
          NewDiaryEntry(
            clientId: s.clientId!,
            date: widget.date,
            mealType: widget.meal,
            foodId: s.food!.id,
            amount: GramsAmount(s.parsedGrams!),
            origin: _origin,
          ),
        );
        if (result is WriteQueued) queued = true;
        s.logged = true;
        done++;
      } catch (e) {
        lastError = e;
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (lastError == null) {
      confirmHaptic(ref);
      showMessage(context, queued ? l10n.entryQueued : l10n.aiLogged(done));
      context.go('/');
    } else {
      showMessage(
        context,
        done == 0
            ? failureMessage(l10n, lastError)
            : l10n.aiPartialFailure(done, pending.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final analysis = _analysis;
    final pendingCount = _pending.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.aiLogTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              mealLabel(l10n, widget.meal),
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          children: [
            Text(
              l10n.aiIntro,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _InputCard(
              controller: _text,
              analyzing: _analyzing,
              listening: _listening,
              onAnalyze: _analyzeText,
              onPhoto: _analyzePhoto,
              onVoice: _toggleVoice,
            ),
            const SizedBox(height: 16),
            if (_analyzing)
              Semantics(
                liveRegion: true,
                label: l10n.aiAnalyzing,
                child: const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (_error != null)
              ErrorView(
                key: const Key('aiError'),
                error: _error!,
                onRetry: () {
                  final last = _lastRequest;
                  if (last != null) _run(last.$1, last.$2);
                },
              )
            else if (analysis != null) ...[
              if (analysis.isSimulated) const _SimulatedBanner(),
              for (final w in analysis.warnings) _WarningTile(code: w),
              for (var i = 0; i < _selections.length; i++)
                _CandidateCard(
                  key: Key('candidate_$i'),
                  index: i,
                  candidate: analysis.candidates[i],
                  selection: _selections[i],
                  enabled: !_saving,
                  onChanged: () => setState(() {}),
                  onSearch: () => context.push('/foods/search?$_queryParams'),
                ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: analysis == null || analysis.candidates.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  key: const Key('aiConfirm'),
                  onPressed: _canConfirm ? _confirm : null,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(l10n.aiConfirm(pendingCount)),
                ),
              ),
            ),
    );
  }
}

class _InputCard extends StatelessWidget {
  const _InputCard({
    required this.controller,
    required this.analyzing,
    required this.listening,
    required this.onAnalyze,
    required this.onPhoto,
    required this.onVoice,
  });

  final TextEditingController controller;
  final bool analyzing;
  final bool listening;
  final VoidCallback onAnalyze;
  final void Function(PhotoSource) onPhoto;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('aiTextField'),
              controller: controller,
              enabled: !analyzing,
              readOnly: listening,
              minLines: 2,
              maxLines: 4,
              maxLength: aiMaxTextLength,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onAnalyze(),
              decoration: InputDecoration(
                labelText: l10n.aiTextLabel,
                hintText: listening ? l10n.aiVoiceListening : l10n.aiTextHint,
                helperText: listening ? l10n.aiVoiceListening : null,
                helperMaxLines: 2,
                suffixIcon: _MicButton(
                  listening: listening,
                  onPressed: analyzing ? null : onVoice,
                ),
              ),
            ),
            Text(
              l10n.aiVoicePrivacy,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('aiAnalyze'),
              onPressed:
                  analyzing || listening || controller.text.trim().isEmpty
                  ? null
                  : onAnalyze,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(l10n.aiAnalyze),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('aiCamera'),
                    onPressed: analyzing
                        ? null
                        : () => onPhoto(PhotoSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(l10n.aiTakePhoto),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('aiGallery'),
                    onPressed: analyzing
                        ? null
                        : () => onPhoto(PhotoSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.aiPickPhoto),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SimulatedBanner extends StatelessWidget {
  const _SimulatedBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const Key('aiSimulatedBanner'),
      color: scheme.tertiaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.science_outlined,
          color: scheme.onTertiaryContainer,
        ),
        title: Text(
          l10n.aiSimulatedTitle,
          style: TextStyle(
            color: scheme.onTertiaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          l10n.aiSimulatedBody,
          style: TextStyle(color: scheme.onTertiaryContainer),
        ),
      ),
    );
  }
}

class _WarningTile extends StatelessWidget {
  const _WarningTile({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = switch (code) {
      'NO_FOOD_DETECTED' => l10n.aiWarningNoFood,
      'POSSIBLE_HIDDEN_FAT' => l10n.aiWarningHiddenFat,
      'LOW_IMAGE_QUALITY' => l10n.aiWarningLowQuality,
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    return ListTile(
      key: Key('aiWarning_$code'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: const Icon(Icons.info_outline_rounded),
      title: Text(text),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({
    super.key,
    required this.index,
    required this.candidate,
    required this.selection,
    required this.enabled,
    required this.onChanged,
    required this.onSearch,
  });

  final int index;
  final AiCandidate candidate;
  final _Selection selection;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.localeName;
    final range = candidate.portionGrams;
    final title = candidate.preparation == null
        ? candidate.label
        : '${candidate.label} (${candidate.preparation})';
    final confidence = switch (candidate.confidence) {
      AiConfidence.low => l10n.aiConfidenceLow,
      AiConfidence.medium => l10n.aiConfidenceMedium,
      AiConfidence.high => l10n.aiConfidenceHigh,
    };
    final hasMatches = candidate.matches.isNotEmpty;
    final editable = enabled && !selection.logged;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  key: Key('candidateInclude_$index'),
                  value: selection.include && hasMatches,
                  semanticLabel: l10n.aiInclude(candidate.label),
                  onChanged: editable && hasMatches
                      ? (v) {
                          selection.include = v ?? false;
                          onChanged();
                        }
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      Text(
                        '$confidence · ${l10n.aiRange(formatAmount(range.min, locale), formatAmount(range.max, locale))}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selection.logged)
                  Icon(
                    Icons.check_circle_rounded,
                    color: theme.colorScheme.primary,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: hasMatches
                  ? _MatchEditor(
                      index: index,
                      candidate: candidate,
                      selection: selection,
                      enabled: editable && selection.include,
                      onChanged: onChanged,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.aiNoMatch),
                        TextButton.icon(
                          key: Key('candidateSearch_$index'),
                          onPressed: onSearch,
                          icon: const Icon(Icons.search_rounded),
                          label: Text(l10n.aiSearchManually),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchEditor extends StatelessWidget {
  const _MatchEditor({
    required this.index,
    required this.candidate,
    required this.selection,
    required this.enabled,
    required this.onChanged,
  });

  final int index;
  final AiCandidate candidate;
  final _Selection selection;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final invalid =
        selection.grams.text.isNotEmpty && selection.parsedGrams == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: Key('candidateMatch_$index'),
          initialValue: selection.food?.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.aiMatchLabel),
          items: [
            for (final f in candidate.matches)
              DropdownMenuItem(
                value: f.id,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${f.name} · ${l10n.kcalPer100g(formatKcal(f.energyKcalPer100g, locale))}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (f.source.isSynthetic) ...[
                      const SizedBox(width: 6),
                      const DemoBadge(),
                    ],
                  ],
                ),
              ),
          ],
          onChanged: enabled
              ? (id) {
                  selection.food = candidate.matches.firstWhere(
                    (f) => f.id == id,
                  );
                  onChanged();
                }
              : null,
        ),
        const SizedBox(height: 12),
        TextField(
          key: Key('candidateGrams_$index'),
          controller: selection.grams,
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: l10n.aiGramsLabel,
            suffixText: 'g',
            errorText: invalid ? l10n.aiGramsInvalid : null,
          ),
        ),
      ],
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.listening, required this.onPressed});

  final bool listening;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: IconButton(
        key: const Key('aiVoice'),
        tooltip: listening ? l10n.aiVoiceStop : l10n.aiVoiceStart,
        isSelected: listening,
        style: listening
            ? IconButton.styleFrom(
                backgroundColor: scheme.errorContainer,
                foregroundColor: scheme.onErrorContainer,
              )
            : null,
        icon: Icon(listening ? Icons.stop_rounded : Icons.mic_none_rounded),
        onPressed: onPressed,
      ),
    );
  }
}
