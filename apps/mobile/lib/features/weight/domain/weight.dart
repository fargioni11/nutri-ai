import '../../../core/models/json_utils.dart';

class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.date,
    required this.weightKg,
    this.source = WeightSource.manual,
  });

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
    id: json['id'] as String,
    date: json['date'] as String,
    weightKg: readRequiredNum(json['weightKg'], 'weightKg'),
    source: json['source'] == 'health'
        ? WeightSource.health
        : WeightSource.manual,
  );

  final String id;

  /// `YYYY-MM-DD`.
  final String date;
  final num weightKg;
  final WeightSource source;
}

/// Typed in the app, or imported from Apple Health / Health Connect (ADR-0016).
enum WeightSource { manual, health }

abstract interface class WeightRepository {
  Future<List<WeightEntry>> list({required String from, required String to});
  Future<WeightEntry> upsert({
    required String date,
    required num weightKg,
    WeightSource source = WeightSource.manual,
  });
}
