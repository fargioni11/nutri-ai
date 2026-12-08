import '../../../core/models/json_utils.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/models/nutrients.dart';
import '../../../core/models/targets.dart';
import '../../foods/domain/food.dart';

/// Limits mirrored from the API contract (validated again by the backend).
abstract final class PlanLimits {
  static const days = 7;
  static const pastDays = 31;
  static const futureDays = 120;
  static const gramsMin = 0.01;
  static const gramsMax = 5000;
  static const quantityStep = 0.5;
  static const quantityMax = 50.0;
}

/// Planned amount: grams, or a portion × quantity (follows later portion edits).
sealed class PlanAmount {
  const PlanAmount();

  Map<String, dynamic> toJson();
}

class PlanGrams extends PlanAmount {
  const PlanGrams(this.grams);

  final num grams;

  @override
  Map<String, dynamic> toJson() => {'grams': grams};
}

class PlanPortion extends PlanAmount {
  const PlanPortion({required this.portionId, required this.quantity});

  final String portionId;
  final num quantity;

  @override
  Map<String, dynamic> toJson() => {
    'portionId': portionId,
    'quantity': quantity,
  };
}

/// Body of `PUT /v1/plan/entries/{id}` (full state).
class PlanEntryInput {
  const PlanEntryInput({
    required this.date,
    required this.mealType,
    required this.foodId,
    required this.amount,
  });

  final String date;
  final MealType mealType;
  final String foodId;
  final PlanAmount amount;

  Map<String, dynamic> toJson() => {
    'date': date,
    'mealType': mealType.name,
    'foodId': foodId,
    ...amount.toJson(),
  };
}

class PlanEntry {
  const PlanEntry({
    required this.id,
    required this.date,
    required this.mealType,
    required this.foodId,
    required this.foodName,
    this.brand,
    required this.source,
    required this.grams,
    this.portion,
    this.quantity,
    required this.nutrients,
    this.diaryEntryId,
  });

  factory PlanEntry.fromJson(Map<String, dynamic> json) {
    final food = asJsonMap(json['food']);
    final portion = json['portion'];
    return PlanEntry(
      id: json['id'] as String,
      date: json['date'] as String,
      mealType: MealType.fromJson(json['mealType'] as String),
      foodId: food['id'] as String,
      foodName: food['name'] as String? ?? '',
      brand: food['brand'] as String?,
      source: FoodSource.fromJson(asJsonMap(food['source'])),
      grams: readRequiredNum(json['grams'], 'grams'),
      portion: portion is Map<String, dynamic>
          ? Portion.fromJson(portion)
          : null,
      quantity: readNum(json['quantity']),
      nutrients: Nutrients.fromJson(asJsonMap(json['nutrients'])),
      diaryEntryId: json['diaryEntryId'] as String?,
    );
  }

  final String id;
  final String date;
  final MealType mealType;
  final String foodId;
  final String foodName;
  final String? brand;
  final FoodSource source;
  final num grams;
  final Portion? portion;
  final num? quantity;
  final Nutrients nutrients;
  final String? diaryEntryId;

  bool get isLogged => diaryEntryId != null;

  PlanAmount get amount => portion != null && quantity != null
      ? PlanPortion(portionId: portion!.id, quantity: quantity!)
      : PlanGrams(grams);
}

class PlanDay {
  const PlanDay({
    required this.date,
    required this.totals,
    this.unknown = const {},
    required this.entries,
  });

  factory PlanDay.fromJson(Map<String, dynamic> json) {
    final unknownJson = asJsonMap(json['unknown']);
    return PlanDay(
      date: json['date'] as String,
      totals: Nutrients.fromJson(asJsonMap(json['totals'])),
      unknown: {
        for (final key in NutrientKey.values)
          if (unknownJson[key.name] case final num n when n > 0) key: n.toInt(),
      },
      entries: asJsonList(json['entries']).map(PlanEntry.fromJson).toList(),
    );
  }

  final String date;
  final Nutrients totals;

  /// Items lacking each nutrient (only keys with count > 0).
  final Map<NutrientKey, int> unknown;
  final List<PlanEntry> entries;

  List<PlanEntry> entriesFor(MealType meal) =>
      entries.where((e) => e.mealType == meal).toList();
}

class PlanRange {
  const PlanRange({
    required this.from,
    required this.to,
    this.targets,
    required this.days,
  });

  factory PlanRange.fromJson(Map<String, dynamic> json) => PlanRange(
    from: json['from'] as String,
    to: json['to'] as String,
    targets: Targets.maybeFromJson(json['targets']),
    days: asJsonList(json['days']).map(PlanDay.fromJson).toList(),
  );

  final String from;
  final String to;
  final Targets? targets;
  final List<PlanDay> days;
}
