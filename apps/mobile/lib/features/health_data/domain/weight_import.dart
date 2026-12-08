import '../../../core/utils/dates.dart';
import '../../weight/domain/weight.dart';

/// Days read from Apple Health / Health Connect (ADR-0016). Health Connect
/// only allows 30 days of history without an extra permission.
const healthImportDays = 30;

/// Same limits as `PUT /v1/weights` (the backend validates again).
const minImportKg = 35.0;
const maxImportKg = 300.0;

/// One weight sample from the OS health store, in kilograms.
class WeightSample {
  const WeightSample({required this.at, required this.kg});

  final DateTime at;
  final double kg;
}

/// A day the person may import. Existing app values are never overwritten
/// unless the person selects the day ([selectedByDefault] is false then).
class WeightImportCandidate {
  const WeightImportCandidate({
    required this.date,
    required this.kg,
    this.existingKg,
  });

  /// `YYYY-MM-DD` (local day of the sample).
  final String date;
  final double kg;
  final num? existingKg;

  bool get selectedByDefault => existingKg == null;
}

class WeightImportPlan {
  const WeightImportPlan({
    required this.candidates,
    required this.alreadyInApp,
    required this.outOfRange,
  });

  /// Newest first.
  final List<WeightImportCandidate> candidates;

  /// Days whose value already matches the app.
  final int alreadyInApp;

  /// Samples outside 35–300 kg, skipped.
  final int outOfRange;
}

/// Keeps the latest sample of each local day within the window, rounded to
/// 0.01 kg (storage precision), and compares it with the app's weights.
WeightImportPlan planWeightImport({
  required List<WeightSample> samples,
  required List<WeightEntry> existing,
  required DateTime today,
}) {
  final first = toApiDate(addDays(today, -(healthImportDays - 1)));
  final last = toApiDate(today);
  var outOfRange = 0;
  final latest = <String, WeightSample>{};
  for (final s in samples) {
    if (!s.kg.isFinite || s.kg < minImportKg || s.kg > maxImportKg) {
      outOfRange++;
      continue;
    }
    final day = toApiDate(s.at.toLocal());
    if (day.compareTo(first) < 0 || day.compareTo(last) > 0) continue;
    final current = latest[day];
    if (current == null || s.at.isAfter(current.at)) latest[day] = s;
  }
  final inApp = {for (final e in existing) e.date: e.weightKg};
  var alreadyInApp = 0;
  final candidates = <WeightImportCandidate>[];
  for (final MapEntry(key: day, value: s) in latest.entries) {
    final kg = (s.kg * 100).round() / 100;
    final existingKg = inApp[day];
    if (existingKg != null && (existingKg - kg).abs() < 0.005) {
      alreadyInApp++;
      continue;
    }
    candidates.add(
      WeightImportCandidate(date: day, kg: kg, existingKg: existingKg),
    );
  }
  candidates.sort((a, b) => b.date.compareTo(a.date));
  return WeightImportPlan(
    candidates: candidates,
    alreadyInApp: alreadyInApp,
    outOfRange: outOfRange,
  );
}
