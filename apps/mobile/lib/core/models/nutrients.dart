import 'json_utils.dart';

/// Nutrient keys as used by the API (`Nutrients` object and `unknown` map).
enum NutrientKey {
  energyKcal,
  proteinG,
  carbsG,
  fatG,
  fiberG,
  sugarG,
  saturatedFatG,
  sodiumMg,
}

/// Nutrient amounts. Every value is nullable: `null` = unknown, never zero.
class Nutrients {
  const Nutrients({
    this.energyKcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.sugarG,
    this.saturatedFatG,
    this.sodiumMg,
  });

  factory Nutrients.fromJson(Map<String, dynamic> json) => Nutrients(
    energyKcal: readNum(json['energyKcal']),
    proteinG: readNum(json['proteinG']),
    carbsG: readNum(json['carbsG']),
    fatG: readNum(json['fatG']),
    fiberG: readNum(json['fiberG']),
    sugarG: readNum(json['sugarG']),
    saturatedFatG: readNum(json['saturatedFatG']),
    sodiumMg: readNum(json['sodiumMg']),
  );

  final num? energyKcal;
  final num? proteinG;
  final num? carbsG;
  final num? fatG;
  final num? fiberG;
  final num? sugarG;
  final num? saturatedFatG;
  final num? sodiumMg;

  num? operator [](NutrientKey key) => switch (key) {
    NutrientKey.energyKcal => energyKcal,
    NutrientKey.proteinG => proteinG,
    NutrientKey.carbsG => carbsG,
    NutrientKey.fatG => fatG,
    NutrientKey.fiberG => fiberG,
    NutrientKey.sugarG => sugarG,
    NutrientKey.saturatedFatG => saturatedFatG,
    NutrientKey.sodiumMg => sodiumMg,
  };

  /// Serializes keeping explicit nulls (unknown stays unknown).
  Map<String, dynamic> toJson() => {
    for (final key in NutrientKey.values) key.name: this[key],
  };
}
