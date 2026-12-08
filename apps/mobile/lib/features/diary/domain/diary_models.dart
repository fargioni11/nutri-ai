import '../../../core/models/json_utils.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/models/nutrients.dart';
import '../../../core/models/targets.dart';
import '../../foods/domain/food.dart';

class EntryFood {
  const EntryFood({
    required this.id,
    required this.name,
    this.brand,
    required this.source,
  });

  factory EntryFood.fromJson(Map<String, dynamic> json) => EntryFood(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    brand: json['brand'] as String?,
    source: FoodSource.fromJson(asJsonMap(json['source'])),
  );

  final String id;
  final String name;
  final String? brand;
  final FoodSource source;
}

class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.clientId,
    required this.date,
    required this.mealType,
    required this.origin,
    required this.food,
    required this.grams,
    this.portion,
    this.quantity,
    required this.nutrients,
    required this.createdAt,
  });

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: json['id'] as String,
    clientId: json['clientId'] as String? ?? '',
    date: json['date'] as String,
    mealType: MealType.fromJson(json['mealType'] as String? ?? 'snack'),
    origin: EntryOrigin.fromJson(json['origin'] as String?),
    food: EntryFood.fromJson(asJsonMap(json['food'])),
    grams: readRequiredNum(json['grams'], 'grams'),
    portion: Portion.maybeFromJson(json['portion']),
    quantity: readNum(json['quantity']),
    nutrients: Nutrients.fromJson(asJsonMap(json['nutrients'])),
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  final String id;
  final String clientId;
  final String date;
  final MealType mealType;
  final EntryOrigin origin;
  final EntryFood food;
  final num grams;
  final Portion? portion;
  final num? quantity;
  final Nutrients nutrients;
  final DateTime createdAt;
}

class MealSummary {
  const MealSummary({
    required this.mealType,
    required this.totals,
    required this.entries,
  });

  factory MealSummary.fromJson(Map<String, dynamic> json) => MealSummary(
    mealType: MealType.fromJson(json['mealType'] as String? ?? 'snack'),
    totals: Nutrients.fromJson(asJsonMap(json['totals'])),
    entries: asJsonList(json['entries']).map(DiaryEntry.fromJson).toList(),
  );

  final MealType mealType;
  final Nutrients totals;
  final List<DiaryEntry> entries;
}

class WaterEntry {
  const WaterEntry({
    required this.id,
    required this.clientId,
    required this.amountMl,
    required this.createdAt,
  });

  factory WaterEntry.fromJson(Map<String, dynamic> json) => WaterEntry(
    id: json['id'] as String,
    clientId: json['clientId'] as String? ?? '',
    amountMl: readRequiredNum(json['amountMl'], 'amountMl'),
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  final String id;
  final String clientId;
  final num amountMl;
  final DateTime createdAt;
}

class WaterSummary {
  const WaterSummary({
    required this.totalMl,
    this.targetMl,
    this.entries = const [],
  });

  factory WaterSummary.fromJson(Map<String, dynamic> json) => WaterSummary(
    totalMl: readNum(json['totalMl']) ?? 0,
    targetMl: readNum(json['targetMl']),
    entries: asJsonList(json['entries']).map(WaterEntry.fromJson).toList(),
  );

  final num totalMl;
  final num? targetMl;
  final List<WaterEntry> entries;
}

class DaySummary {
  const DaySummary({
    required this.date,
    this.targets,
    required this.totals,
    this.unknown = const {},
    required this.meals,
    required this.water,
  });

  factory DaySummary.fromJson(Map<String, dynamic> json) {
    final unknownJson = asJsonMap(json['unknown']);
    return DaySummary(
      date: json['date'] as String,
      targets: Targets.maybeFromJson(json['targets']),
      totals: Nutrients.fromJson(asJsonMap(json['totals'])),
      unknown: {
        for (final key in NutrientKey.values)
          if (unknownJson[key.name] case final num n when n > 0) key: n.toInt(),
      },
      meals: asJsonList(json['meals']).map(MealSummary.fromJson).toList(),
      water: WaterSummary.fromJson(asJsonMap(json['water'])),
    );
  }

  final String date;
  final Targets? targets;
  final Nutrients totals;

  /// Count of entries lacking each nutrient (only keys with count > 0).
  final Map<NutrientKey, int> unknown;
  final List<MealSummary> meals;
  final WaterSummary water;

  bool get hasIncompleteData => unknown.isNotEmpty;

  bool isIncomplete(NutrientKey key) => (unknown[key] ?? 0) > 0;

  /// Always returns the four meals in canonical order (empty if missing).
  List<MealSummary> get orderedMeals => [
    for (final type in MealType.values)
      meals.firstWhere(
        (m) => m.mealType == type,
        orElse: () => MealSummary(
          mealType: type,
          totals: const Nutrients(),
          entries: const [],
        ),
      ),
  ];

  bool get isEmpty => meals.every((m) => m.entries.isEmpty);
}

/// Amount for a diary write: either a portion with quantity, or raw grams.
sealed class EntryAmount {
  const EntryAmount();

  Map<String, dynamic> toJson();
}

class PortionAmount extends EntryAmount {
  const PortionAmount({required this.portionId, required this.quantity});

  final String portionId;
  final num quantity;

  @override
  Map<String, dynamic> toJson() => {
    'portionId': portionId,
    'quantity': quantity,
  };
}

class GramsAmount extends EntryAmount {
  const GramsAmount(this.grams);

  final num grams;

  @override
  Map<String, dynamic> toJson() => {'grams': grams};
}

class NewDiaryEntry {
  const NewDiaryEntry({
    required this.clientId,
    required this.date,
    required this.mealType,
    required this.foodId,
    required this.amount,
    this.origin = EntryOrigin.search,
  });

  final String clientId;
  final String date;
  final MealType mealType;
  final String foodId;
  final EntryAmount amount;
  final EntryOrigin origin;

  Map<String, dynamic> toJson() => {
    'clientId': clientId,
    'date': date,
    'mealType': mealType.name,
    'foodId': foodId,
    'origin': origin.wireName,
    ...amount.toJson(),
  };
}

class DiaryEntryPatch {
  const DiaryEntryPatch({this.mealType, this.amount});

  final MealType? mealType;
  final EntryAmount? amount;

  Map<String, dynamic> toJson() => {
    if (mealType != null) 'mealType': mealType!.name,
    ...?amount?.toJson(),
  };
}

/// Result of a write that may be deferred while offline.
sealed class WriteResult<T> {
  const WriteResult();
}

class WriteDone<T> extends WriteResult<T> {
  const WriteDone(this.value);

  final T value;
}

class WriteQueued<T> extends WriteResult<T> {
  const WriteQueued();
}

class DayResult {
  const DayResult({
    required this.summary,
    required this.fromCache,
    this.cachedAt,
  });

  final DaySummary summary;

  /// True when the server could not be reached and cached data is shown.
  final bool fromCache;
  final DateTime? cachedAt;
}
