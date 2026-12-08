import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/features/recipes/domain/recipe.dart';

Map<String, Object?> nutrients(num? kcal, {num? fiber}) => {
  'energyKcal': kcal,
  'proteinG': null,
  'carbsG': null,
  'fatG': null,
  'fiberG': fiber,
  'sugarG': null,
  'saturatedFatG': null,
  'sodiumMg': null,
};

void main() {
  test('RecipeDetail parses API JSON including unknown counts', () {
    final r = RecipeDetail.fromJson({
      'id': 'r1',
      'foodId': 'f1',
      'name': 'Guiso',
      'servings': 4,
      'cookedWeightG': 900,
      'rawWeightG': 700,
      'finalWeightG': 900,
      'portion': {'id': 'p1', 'label': 'Porción (1/4)', 'grams': 225},
      'ingredients': [
        {
          'id': 'i1',
          'food': {
            'id': 'fa',
            'name': 'Lentejas',
            'brand': null,
            'source': {
              'code': 'USDA_FDC',
              'label': 'USDA FoodData Central',
              'reference': '123',
              'isSynthetic': false,
            },
          },
          'grams': 700,
          'nutrients': nutrients(812, fiber: null),
        },
      ],
      'totals': nutrients(812, fiber: 0),
      'unknown': {
        'energyKcal': 0,
        'proteinG': 0,
        'carbsG': 0,
        'fatG': 0,
        'fiberG': 1,
        'sugarG': 0,
        'saturatedFatG': 0,
        'sodiumMg': 0,
      },
      'nutrientsPer100g': nutrients(90.2),
      'nutrientsPerPortion': nutrients(203),
      'createdAt': '2026-12-07T10:00:00.000Z',
      'updatedAt': '2026-12-07T10:00:00.000Z',
    });
    expect(r.cookedWeightG, 900);
    expect(r.portion.grams, 225);
    expect(r.ingredients.single.source.code, 'USDA_FDC');
    expect(r.ingredients.single.nutrients.fiberG, isNull);
    expect(r.incompleteNutrients, [NutrientKey.fiberG]);
    expect(r.nutrientsPerPortion.energyKcal, 203);
    expect(r.nutrientsPer100g.fiberG, isNull);
  });

  test('RecipeInput serializes null cooked weight explicitly', () {
    const input = RecipeInput(
      name: 'Guiso',
      servings: 4,
      ingredients: [RecipeIngredientInput(foodId: 'fa', grams: 700)],
    );
    expect(input.toJson(), {
      'name': 'Guiso',
      'servings': 4,
      'cookedWeightG': null,
      'ingredients': [
        {'foodId': 'fa', 'grams': 700},
      ],
    });
  });
}
