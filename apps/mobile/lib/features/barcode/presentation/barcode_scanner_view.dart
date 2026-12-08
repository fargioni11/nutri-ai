import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/l10n/l10n.dart';

/// Camera preview that reports each detected retail barcode value.
///
/// Provided through [barcodeScannerViewProvider] so tests can replace the
/// camera (a platform plugin) with a fake.
typedef BarcodeScannerViewBuilder = Widget Function({
  required ValueChanged<String> onDetected,
  required bool paused,
});

final barcodeScannerViewProvider = Provider<BarcodeScannerViewBuilder>(
  (ref) =>
      ({required onDetected, required paused}) =>
          CameraBarcodeScanner(onDetected: onDetected, paused: paused),
);

class CameraBarcodeScanner extends StatefulWidget {
  const CameraBarcodeScanner({
    super.key,
    required this.onDetected,
    required this.paused,
  });

  final ValueChanged<String> onDetected;
  final bool paused;

  @override
  State<CameraBarcodeScanner> createState() => _CameraBarcodeScannerState();
}

class _CameraBarcodeScannerState extends State<CameraBarcodeScanner> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );

  @override
  void didUpdateWidget(CameraBarcodeScanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused != oldWidget.paused) {
      widget.paused ? _controller.stop() : _controller.start();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: (capture) {
            if (widget.paused) return;
            for (final b in capture.barcodes) {
              final value = b.rawValue;
              if (value != null && value.isNotEmpty) {
                widget.onDetected(value);
                return;
              }
            }
          },
          errorBuilder: (context, error) => _CameraError(
            message: error.errorCode == MobileScannerErrorCode.permissionDenied
                ? l10n.barcodeCameraDenied
                : l10n.barcodeCameraUnavailable,
          ),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final on = state.torchState == TorchState.on;
              return IconButton.filledTonal(
                key: const Key('barcodeTorch'),
                tooltip: on ? l10n.barcodeTorchOff : l10n.barcodeTorchOn,
                isSelected: on,
                icon: Icon(
                  on
                      ? Icons.flashlight_off_rounded
                      : Icons.flashlight_on_rounded,
                ),
                onPressed: _controller.toggleTorch,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}
