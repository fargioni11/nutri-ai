import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/choice_tile.dart';
import '../../../core/widgets/common.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_providers.dart';
import '../domain/profile_models.dart';
import 'goal_rate_selector.dart';
import 'onboarding_result_view.dart';

num? _parseNumber(String text) =>
    num.tryParse(text.trim().replaceAll(',', '.'));

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 6;

  var _step = 0;
  DateTime? _birthDate;
  Sex? _sex;
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _bodyFormKey = GlobalKey<FormState>();
  ActivityLevel? _activity;
  Goal? _goal;
  double _rate = 0;
  String? _timezone;
  var _submitting = false;
  String? _error;
  ProfileResult? _result;

  @override
  void initState() {
    super.initState();
    ref.read(timezoneProviderProvider).currentTimezone().then((tz) {
      if (mounted) setState(() => _timezone = tz);
    });
    _height.addListener(_refresh);
    _weight.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  bool get _heightValid {
    final v = _parseNumber(_height.text);
    return v != null && v >= 120 && v <= 230;
  }

  bool get _weightValid {
    final v = _parseNumber(_weight.text);
    return v != null && v >= 35 && v <= 300;
  }

  bool get _canContinue => switch (_step) {
    0 => _birthDate != null,
    1 => _sex != null,
    2 => _heightValid && _weightValid,
    3 => _activity != null,
    4 => _goal != null,
    _ => _timezone != null && !_submitting,
  };

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 30, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked != null) setState(() => _birthDate = dateOnly(picked));
  }

  Future<void> _next() async {
    if (_step == 2 && !_bodyFormKey.currentState!.validate()) return;
    if (_step < _steps - 1) {
      setState(() => _step++);
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final l10n = context.l10n;
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .saveProfile(
            ProfileInput(
              birthDate: toApiDate(_birthDate!),
              sex: _sex!,
              heightCm: _parseNumber(_height.text)!,
              weightKg: _parseNumber(_weight.text)!,
              activityLevel: _activity!,
              goal: _goal!,
              weeklyRateKg: _rate,
              timezone: _timezone!,
            ),
          );
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = _result;
    if (result != null) {
      return OnboardingResultView(
        result: result,
        onStart: () =>
            ref.read(authControllerProvider.notifier).completeOnboarding(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.onboardingTitle),
        leading: _step == 0
            ? null
            : BackButton(onPressed: () => setState(() => _step--)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: (_step + 1) / _steps),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    l10n.onboardingStepOf('${_step + 1}', '$_steps'),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  _buildStep(context),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('onboardingNext'),
                  onPressed: _canContinue ? _next : null,
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(
                          _step == _steps - 1
                              ? l10n.calculateTargets
                              : l10n.next,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
    ),
  );

  Widget _buildStep(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _title(l10n.birthDateTitle),
            OutlinedButton.icon(
              key: const Key('birthDateButton'),
              onPressed: _pickBirthDate,
              icon: const Icon(Icons.calendar_month_rounded),
              label: Text(
                _birthDate == null
                    ? l10n.birthDateSelect
                    : DateFormat.yMMMMd(locale).format(_birthDate!),
              ),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _title(l10n.sexTitle),
            for (final sex in Sex.values)
              ChoiceTile(
                key: Key('sex_${sex.name}'),
                title: sex == Sex.female ? l10n.sexFemale : l10n.sexMale,
                selected: _sex == sex,
                onTap: () => setState(() => _sex = sex),
              ),
            Text(l10n.sexHelp, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
      case 2:
        final numberFormatter = FilteringTextInputFormatter.allow(
          RegExp(r'[0-9.,]'),
        );
        return Form(
          key: _bodyFormKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _title(l10n.bodyTitle),
              TextFormField(
                key: const Key('heightField'),
                controller: _height,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [numberFormatter],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.heightLabel),
                validator: (_) => _heightValid ? null : l10n.heightRange,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('weightField'),
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [numberFormatter],
                decoration: InputDecoration(labelText: l10n.weightLabel),
                validator: (_) => _weightValid ? null : l10n.weightRange,
              ),
            ],
          ),
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _title(l10n.activityTitle),
            for (final level in ActivityLevel.values)
              ChoiceTile(
                key: Key('activity_${level.name}'),
                title: activityLabel(l10n, level),
                subtitle: activityHelp(l10n, level),
                selected: _activity == level,
                onTap: () => setState(() => _activity = level),
              ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _title(l10n.goalTitle),
            GoalRateSelector(
              goal: _goal,
              rate: _rate,
              onChanged: (goal, rate) => setState(() {
                _goal = goal;
                _rate = rate;
              }),
            ),
          ],
        );
      default:
        return _ReviewStep(
          rows: [
            (
              l10n.birthDateTitle,
              DateFormat.yMMMMd(locale).format(_birthDate!),
            ),
            (l10n.sexTitle, _sex == Sex.female ? l10n.sexFemale : l10n.sexMale),
            (l10n.heightLabel, _height.text),
            (l10n.weightLabel, _weight.text),
            (l10n.activityTitle, activityLabel(l10n, _activity!)),
            (l10n.goalTitle, goalLabel(l10n, _goal!)),
            if (_goal != Goal.maintain)
              (
                l10n.rateTitle,
                _rate == 0 ? l10n.rateNone : l10n.rateKg('$_rate'),
              ),
            (l10n.timezoneLabel, _timezone ?? '…'),
          ],
          title: _title(l10n.reviewTitle),
          disclaimer: l10n.wellnessDisclaimer,
        );
    }
  }
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({
    required this.rows,
    required this.title,
    required this.disclaimer,
  });

  final List<(String, String)> rows;
  final Widget title;
  final String disclaimer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final (label, value) in rows)
                  ListTile(
                    title: Text(label, style: theme.textTheme.bodyMedium),
                    subtitle: Text(value, style: theme.textTheme.titleMedium),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        InfoBanner(icon: Icons.favorite_outline_rounded, message: disclaimer),
      ],
    );
  }
}
