import 'json_utils.dart';

/// Daily targets computed by the backend. The client only displays them.
class Targets {
  const Targets({
    required this.energyKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.waterMl,
    required this.method,
    required this.minimumApplied,
  });

  factory Targets.fromJson(Map<String, dynamic> json) => Targets(
    energyKcal: readRequiredNum(json['energyKcal'], 'energyKcal'),
    proteinG: readRequiredNum(json['proteinG'], 'proteinG'),
    carbsG: readRequiredNum(json['carbsG'], 'carbsG'),
    fatG: readRequiredNum(json['fatG'], 'fatG'),
    fiberG: readRequiredNum(json['fiberG'], 'fiberG'),
    waterMl: readRequiredNum(json['waterMl'], 'waterMl'),
    method: json['method'] as String? ?? '',
    minimumApplied: json['minimumApplied'] as bool? ?? false,
  );

  static Targets? maybeFromJson(Object? json) =>
      json is Map<String, dynamic> ? Targets.fromJson(json) : null;

  final num energyKcal;
  final num proteinG;
  final num carbsG;
  final num fatG;
  final num fiberG;
  final num waterMl;
  final String method;
  final bool minimumApplied;

  Map<String, dynamic> toJson() => {
    'energyKcal': energyKcal,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'fiberG': fiberG,
    'waterMl': waterMl,
    'method': method,
    'minimumApplied': minimumApplied,
  };
}
