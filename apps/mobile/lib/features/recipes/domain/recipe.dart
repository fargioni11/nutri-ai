import '../../../core/models/json_utils.dart';
import '../../../core/models/nutrients.dart';
import '../../foods/domain/food.dart';

/// Limits mirrored from the API (validated there too).
abstract final class RecipeLimits {
  static const maxIngredients = 50;
  static const maxServings = 50;
  static const minIngredientGrams = 0.01;
  static const maxIngredientGrams = 5000;
  static const maxWeightG = 20000;
}

class RecipeIngredientInput {
  const RecipeIngredientInput({required this.foodId, required this.grams});

  final String foodId;
  final num grams;

  Map<String, dynamic> toJson() => {'foodId': foodId, 'grams': grams};
}

class RecipeInput {
  const RecipeInput({
    required this.name,
    required this.servings,
    this.cookedWeightG,
    required this.ingredients,
  });

  final String name;
  final int servings;

  /// Weighed cooked total; `null` ⇒ the backend uses the raw sum.
  final num? cookedWeightG;
  final List<RecipeIngredientInput> ingredients;

  Map<String, dynamic> toJson() => {
    'name': name,
    'servings': servings,
    'cookedWeightG': cookedWeightG,
    'ingredients': [for (final i in ingredients) i.toJson()],
  };
}

class RecipeIngredient {
  const RecipeIngredient({
    required this.id,
    required this.foodId,
    required this.name,
    this.brand,
    required this.source,
    required this.grams,
    required this.nutrients,
  });

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    final food = asJsonMap(json['food']);
    return RecipeIngredient(
      id: json['id'] as String,
      foodId: food['id'] as String,
      name: food['name'] as String? ?? '',
      brand: food['brand'] as String?,
      source: FoodSource.fromJson(asJsonMap(food['source'])),
      grams: readRequiredNum(json['grams'], 'grams'),
      nutrients: Nutrients.fromJson(asJsonMap(json['nutrients'])),
    );
  }

  final String id;
  final String foodId;
  final String name;
  final String? brand;
  final FoodSource source;
  final num grams;

  /// This ingredient's contribution (computed by the backend).
  final Nutrients nutrients;
}

class RecipeDetail {
  const RecipeDetail({
    required this.id,
    required this.foodId,
    required this.name,
    required this.servings,
    this.cookedWeightG,
    required this.rawWeightG,
    required this.finalWeightG,
    required this.portion,
    required this.ingredients,
    required this.totals,
    required this.unknown,
    required this.nutrientsPer100g,
    required this.nutrientsPerPortion,
  });

  factory RecipeDetail.fromJson(Map<String, dynamic> json) {
    final unknown = asJsonMap(json['unknown']);
    return RecipeDetail(
      id: json['id'] as String,
      foodId: json['foodId'] as String,
      name: json['name'] as String? ?? '',
      servings: (json['servings'] as num).toInt(),
      cookedWeightG: readNum(json['cookedWeightG']),
      rawWeightG: readRequiredNum(json['rawWeightG'], 'rawWeightG'),
      finalWeightG: readRequiredNum(json['finalWeightG'], 'finalWeightG'),
      portion: Portion.fromJson(asJsonMap(json['portion'])),
      ingredients: [
        for (final i in (json['ingredients'] as List<Object?>? ?? const []))
          RecipeIngredient.fromJson(asJsonMap(i)),
      ],
      totals: Nutrients.fromJson(asJsonMap(json['totals'])),
      unknown: {
        for (final key in NutrientKey.values)
          key: (unknown[key.name] as num?)?.toInt() ?? 0,
      },
      nutrientsPer100g: Nutrients.fromJson(asJsonMap(json['nutrientsPer100g'])),
      nutrientsPerPortion: Nutrients.fromJson(
        asJsonMap(json['nutrientsPerPortion']),
      ),
    );
  }

  final String id;

  /// Derived food logged in the diary (`origin: recipe`).
  final String foodId;
  final String name;
  final int servings;
  final num? cookedWeightG;
  final num rawWeightG;
  final num finalWeightG;
  final Portion portion;
  final List<RecipeIngredient> ingredients;
  final Nutrients totals;

  /// Ingredients without data per nutrient (> 0 ⇒ that nutrient is unknown).
  final Map<NutrientKey, int> unknown;
  final Nutrients nutrientsPer100g;
  final Nutrients nutrientsPerPortion;

  List<NutrientKey> get incompleteNutrients => [
    for (final e in unknown.entries)
      if (e.value > 0) e.key,
  ];
}

class RecipeSummary {
  const RecipeSummary({
    required this.id,
    required this.foodId,
    required this.name,
    required this.servings,
    required this.portionGrams,
    this.energyKcalPerPortion,
    required this.ingredientCount,
  });

  factory RecipeSummary.fromJson(Map<String, dynamic> json) => RecipeSummary(
    id: json['id'] as String,
    foodId: json['foodId'] as String,
    name: json['name'] as String? ?? '',
    servings: (json['servings'] as num).toInt(),
    portionGrams: readRequiredNum(json['portionGrams'], 'portionGrams'),
    energyKcalPerPortion: readNum(json['energyKcalPerPortion']),
    ingredientCount: (json['ingredientCount'] as num).toInt(),
  );

  final String id;
  final String foodId;
  final String name;
  final int servings;
  final num portionGrams;
  final num? energyKcalPerPortion;
  final int ingredientCount;
}
