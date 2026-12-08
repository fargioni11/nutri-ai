import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/network/app_failure.dart';
import '../../foods/data/food_providers.dart';
import '../domain/barcode.dart';
import 'barcode_scanner_view.dart';

/// Scan (or type) a retail barcode, look it up and open the food detail with
/// `origin: barcode`. Unknown codes offer creating an own food with the code.
class BarcodeScanScreen extends ConsumerStatefulWidget {
  const BarcodeScanScreen({super.key, required this.meal, required this.date});

  final MealType meal;
  final String date;

  @override
  ConsumerState<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

sealed class _ScanState {
  const _ScanState();
}

class _Scanning extends _ScanState {
  const _Scanning();
}

class _LookingUp extends _ScanState {
  const _LookingUp(this.code);
  final String code;
}

class _NotFound extends _ScanState {
  const _NotFound(this.code);
  final String code;
}

class _Failed extends _ScanState {
  const _Failed(this.code, this.error);
  final String code;
  final Object error;
}

class _BarcodeScanScreenState extends ConsumerState<BarcodeScanScreen> {
  final _manual = TextEditingController();
  _ScanState _state = const _Scanning();
  String? _manualError;

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  String get _queryParams => 'meal=${widget.meal.name}&date=${widget.date}';

  void _onDetected(String raw) {
    if (_state is! _Scanning) return;
    final code = normalizeBarcode(raw);
    // The camera can misread; ignore anything that is not a valid code.
    if (validateBarcode(code) != BarcodeValidation.valid) return;
    _lookup(code);
  }

  void _submitManual() {
    final l10n = context.l10n;
    final code = normalizeBarcode(_manual.text);
    final error = switch (validateBarcode(code)) {
      BarcodeValidation.valid => null,
      BarcodeValidation.invalidFormat => l10n.barcodeInvalidFormat,
      BarcodeValidation.invalidCheckDigit => l10n.barcodeInvalidCheckDigit,
    };
    setState(() => _manualError = error);
    if (error != null) return;
    FocusScope.of(context).unfocus();
    _lookup(code);
  }

  Future<void> _lookup(String code) async {
    HapticFeedback.selectionClick();
    setState(() => _state = _LookingUp(code));
    try {
      final food = await ref.read(foodRepositoryProvider).getByBarcode(code);
      if (!mounted) return;
      context.pushReplacement('/foods/${food.id}?$_queryParams&origin=barcode');
    } on AppFailure catch (e) {
      if (!mounted) return;
      setState(
        () => _state = e.kind == FailureKind.notFound
            ? _NotFound(code)
            : _Failed(code, e),
      );
    } catch (e) {
      if (mounted) setState(() => _state = _Failed(code, e));
    }
  }

  void _scanAgain() => setState(() {
    _state = const _Scanning();
    _manual.clear();
    _manualError = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scanner = ref.watch(barcodeScannerViewProvider);
    final state = _state;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.barcodeTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Semantics(
                      label: l10n.barcodeCameraSemantics,
                      child: scanner(
                        onDetected: _onDetected,
                        paused: state is! _Scanning,
                      ),
                    ),
                    const IgnorePointer(child: _ScanFrame()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: switch (state) {
                _Scanning() => _ManualEntry(
                  key: const ValueKey('manual'),
                  controller: _manual,
                  error: _manualError,
                  onSubmit: _submitManual,
                ),
                _LookingUp(:final code) => _StatusCard(
                  key: const ValueKey('lookup'),
                  icon: const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  title: l10n.barcodeLookingUp,
                  code: code,
                ),
                _NotFound(:final code) => _StatusCard(
                  key: const ValueKey('notFound'),
                  icon: const Icon(Icons.search_off_rounded),
                  title: l10n.barcodeNotFoundTitle,
                  body: l10n.barcodeNotFoundBody,
                  code: code,
                  actions: [
                    FilledButton.icon(
                      key: const Key('barcodeCreateFood'),
                      onPressed: () => context.pushReplacement(
                        '/foods/new?$_queryParams&barcode=$code',
                      ),
                      icon: const Icon(Icons.edit_note_rounded),
                      label: Text(l10n.barcodeCreateFood),
                    ),
                    OutlinedButton(
                      key: const Key('barcodeScanAgain'),
                      onPressed: _scanAgain,
                      child: Text(l10n.barcodeScanAgain),
                    ),
                  ],
                ),
                _Failed(:final code, :final error) => _StatusCard(
                  key: const ValueKey('failed'),
                  icon: const Icon(Icons.cloud_off_rounded),
                  title: failureMessage(l10n, error),
                  code: code,
                  actions: [
                    FilledButton(
                      key: const Key('barcodeRetry'),
                      onPressed: () => _lookup(code),
                      child: Text(l10n.retry),
                    ),
                    OutlinedButton(
                      onPressed: _scanAgain,
                      child: Text(l10n.barcodeScanAgain),
                    ),
                  ],
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) => Center(
    child: FractionallySizedBox(
      widthFactor: 0.78,
      heightFactor: 0.42,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 3),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
  );
}

class _ManualEntry extends StatelessWidget {
  const _ManualEntry({
    super.key,
    required this.controller,
    required this.error,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.barcodeHint, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        TextField(
          key: const Key('barcodeManualField'),
          controller: controller,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.search,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9 -]')),
          ],
          maxLength: 18,
          onSubmitted: (_) => onSubmit(),
          decoration: InputDecoration(
            labelText: l10n.barcodeManualLabel,
            errorText: error,
            prefixIcon: const Icon(Icons.dialpad_rounded),
          ),
        ),
        OutlinedButton(
          key: const Key('barcodeManualSubmit'),
          onPressed: onSubmit,
          child: Text(l10n.barcodeManualSubmit),
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    super.key,
    required this.icon,
    required this.title,
    required this.code,
    this.body,
    this.actions = const [],
  });

  final Widget icon;
  final String title;
  final String? body;
  final String code;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  icon,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.barcodeCode(code),
              key: const Key('barcodeCode'),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (body != null) ...[const SizedBox(height: 8), Text(body!)],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 16),
              for (final a in actions)
                Padding(padding: const EdgeInsets.only(top: 8), child: a),
            ],
          ],
        ),
      ),
    );
  }
}
