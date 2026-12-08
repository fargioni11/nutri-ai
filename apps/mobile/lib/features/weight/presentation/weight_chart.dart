import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/formatters.dart';
import '../domain/weight.dart';

/// Minimal line chart (no chart library). X = calendar day within the window,
/// Y = weight. Entries must be sorted ascending by date.
class WeightChart extends StatelessWidget {
  const WeightChart({
    super.key,
    required this.entries,
    required this.from,
    required this.to,
  });

  final List<WeightEntry> entries;
  final DateTime from;
  final DateTime to;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final locale = context.localeName;
    final values = entries.map((e) => e.weightKg).toList();
    final min = values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b);
    final max = values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);
    return Semantics(
      container: true,
      label: l10n.weightChartSemantics(
        entries.length,
        formatAmount(min, locale, maxDecimals: 1),
        formatAmount(max, locale, maxDecimals: 1),
      ),
      excludeSemantics: true,
      child: SizedBox(
        height: 180,
        child: CustomPaint(
          painter: WeightChartPainter(
            points: [
              for (final e in entries)
                (
                  day: parseApiDate(e.date).difference(from).inHours / 24,
                  kg: e.weightKg.toDouble(),
                ),
            ],
            totalDays: to.difference(from).inHours / 24,
            lineColor: scheme.primary,
            gridColor: scheme.outlineVariant,
            labelStyle: Theme.of(context).textTheme.labelSmall!
                .copyWith(color: scheme.onSurfaceVariant),
            formatLabel: (v) => formatAmount(v, locale, maxDecimals: 1),
          ),
        ),
      ),
    );
  }
}

class WeightChartPainter extends CustomPainter {
  WeightChartPainter({
    required this.points,
    required this.totalDays,
    required this.lineColor,
    required this.gridColor,
    required this.labelStyle,
    required this.formatLabel,
  });

  final List<({double day, double kg})> points;
  final double totalDays;
  final Color lineColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final String Function(num) formatLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const leftPad = 40.0;
    const verticalPad = 12.0;
    final chart = Rect.fromLTRB(
      leftPad,
      verticalPad,
      size.width - 8,
      size.height - verticalPad,
    );
    var minKg = points.map((p) => p.kg).reduce((a, b) => a < b ? a : b);
    var maxKg = points.map((p) => p.kg).reduce((a, b) => a > b ? a : b);
    if (maxKg - minKg < 1) {
      minKg -= 0.5;
      maxKg += 0.5;
    }
    final span = maxKg - minKg;
    final days = totalDays <= 0 ? 1.0 : totalDays;

    Offset toOffset(({double day, double kg}) p) => Offset(
      chart.left + chart.width * (p.day / days).clamp(0.0, 1.0),
      chart.bottom - chart.height * ((p.kg - minKg) / span),
    );

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final kg in [minKg, (minKg + maxKg) / 2, maxKg]) {
      final y = chart.bottom - chart.height * ((kg - minKg) / span);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
      final tp = TextPainter(
        text: TextSpan(text: formatLabel(kg), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPad - 4);
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final line = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final o = toOffset(points[i]);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(path, line);
    final dot = Paint()..color = lineColor;
    for (final p in points) {
      canvas.drawCircle(toOffset(p), 4, dot);
    }
  }

  @override
  bool shouldRepaint(WeightChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.gridColor != gridColor;
}
