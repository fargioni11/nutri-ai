import '../../../core/models/json_utils.dart';
import '../../foods/domain/food.dart';

/// Model confidence for a detected item. Never a nutrition claim.
enum AiConfidence {
  low,
  medium,
  high;

  static AiConfidence fromJson(Object? value) => switch (value) {
    'high' => AiConfidence.high,
    'medium' => AiConfidence.medium,
    _ => AiConfidence.low,
  };
}

/// Estimated grams range; the user always picks the final amount.
class PortionRange {
  const PortionRange({
    required this.min,
    required this.max,
    required this.suggested,
  });

  factory PortionRange.fromJson(Map<String, dynamic> json) => PortionRange(
    min: readRequiredNum(json['min'], 'min'),
    max: readRequiredNum(json['max'], 'max'),
    suggested: readRequiredNum(json['suggested'], 'suggested'),
  );

  final num min;
  final num max;
  final num suggested;
}

/// One item the model thinks is on the plate, plus catalog matches.
///
/// The model never provides nutrients: they come from the matched food.
class AiCandidate {
  const AiCandidate({
    required this.label,
    this.preparation,
    required this.confidence,
    required this.portionGrams,
    required this.matches,
  });

  factory AiCandidate.fromJson(Map<String, dynamic> json) => AiCandidate(
    label: json['label'] as String? ?? '',
    preparation: json['preparation'] as String?,
    confidence: AiConfidence.fromJson(json['confidence']),
    portionGrams: PortionRange.fromJson(asJsonMap(json['portionGrams'])),
    matches: [
      for (final m in (json['matches'] as List<Object?>? ?? const []))
        FoodSummary.fromJson(asJsonMap(m)),
    ],
  );

  final String label;
  final String? preparation;
  final AiConfidence confidence;
  final PortionRange portionGrams;
  final List<FoodSummary> matches;
}

class MealAnalysis {
  const MealAnalysis({
    required this.analysisId,
    required this.provider,
    required this.isSimulated,
    required this.candidates,
    required this.warnings,
  });

  factory MealAnalysis.fromJson(Map<String, dynamic> json) => MealAnalysis(
    analysisId: json['analysisId'] as String,
    provider: json['provider'] as String? ?? '',
    // Defaults to simulated: never present an unknown result as real.
    isSimulated: json['isSimulated'] as bool? ?? true,
    candidates: [
      for (final c in (json['candidates'] as List<Object?>? ?? const []))
        AiCandidate.fromJson(asJsonMap(c)),
    ],
    warnings: [
      for (final w in (json['warnings'] as List<Object?>? ?? const []))
        if (w is String) w,
    ],
  );

  final String analysisId;
  final String provider;
  final bool isSimulated;
  final List<AiCandidate> candidates;

  /// `NO_FOOD_DETECTED` | `POSSIBLE_HIDDEN_FAT` | `LOW_IMAGE_QUALITY`.
  final List<String> warnings;
}
