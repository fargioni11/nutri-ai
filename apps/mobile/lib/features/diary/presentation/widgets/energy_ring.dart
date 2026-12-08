import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';

/// Animated ring: consumed energy vs target. Exceeding the target is shown in
/// a calm neutral tone, never as an alarm.
class EnergyRing extends StatelessWidget {
  const EnergyRing({
    super.key,
    required this.consumed,
    required this.target,
    this.size = 176,
  });

  final num? consumed;
  final num? target;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = context.nutritionColors;
    final locale = context.localeName;
    final consumedValue = consumed;
    final targetValue = target;
    final hasProgress =
        consumedValue != null && targetValue != null && targetValue > 0;
    final progress = hasProgress ? consumedValue / targetValue : 0.0;
    final exceeded = progress > 1;
    final diff = hasProgress ? (targetValue - consumedValue).round() : null;

    final status = diff == null
        ? (targetValue == null ? l10n.noTarget : '')
        : diff >= 0
        ? l10n.remainingKcal(formatKcal(diff, locale))
        : l10n.overTargetKcal(formatKcal(-diff, locale));

    final semantics = l10n.energyRingSemantics(
      formatKcal(consumedValue, locale),
      formatKcal(targetValue, locale),
      status,
    );

    return Semantics(
      container: true,
      label: semantics,
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox.square(
            dimension: size,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0).toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => CustomPaint(
                painter: RingPainter(
                  progress: value,
                  color: exceeded ? colors.exceeded : colors.energy,
                  trackColor: colors.track,
                  strokeWidth: 14,
                ),
                child: child,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatKcal(consumedValue, locale),
                          key: const Key('energyConsumed'),
                          style: theme.textTheme.headlineMedium,
                        ),
                        Text(
                          targetValue == null
                              ? l10n.kcalUnit
                              : l10n.consumedOf(
                                  formatKcal(targetValue, locale),
                                ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (status.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              status,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RingPainter extends CustomPainter {
  RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);
    if (progress <= 0) return;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * progress, false, arc);
  }

  @override
  bool shouldRepaint(RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}
