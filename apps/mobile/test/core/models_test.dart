import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/network/app_failure.dart';
import 'package:nutri_ai/core/utils/formatters.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';
import 'package:nutri_ai/features/onboarding/domain/profile_models.dart';

import '../helpers/fixtures.dart';

void main() {
  group('Nutrients', () {
    test('null stays null (unknown), never 0', () {
      final n = Nutrients.fromJson({
        'energyKcal': 120,
        'proteinG': 0,
        'carbsG': null,
        'fatG': 1.5,
      });
      expect(n.energyKcal, 120);
      expect(n.proteinG, 0);
      expect(n.carbsG, isNull);
      expect(n.fiberG, isNull, reason: 'missing key is unknown');
      expect(n.toJson()['carbsG'], isNull);
      expect(n.toJson().containsKey('sodiumMg'), isTrue);
    });

    test('formatter renders unknown as an em dash', () {
      expect(formatKcal(null, 'es'), unknownValue);
      expect(formatKcal(0, 'es'), '0');
      expect(formatGrams(12.34, 'es'), '12,3');
    });
  });

  group('DaySummary', () {
    final day = DaySummary.fromJson(daySummaryJsonWithUnknowns());

    test('parses totals with null nutrients and unknown counts', () {
      expect(day.totals.energyKcal, 650);
      expect(day.totals.fiberG, isNull);
      expect(day.unknown, {NutrientKey.proteinG: 1, NutrientKey.fiberG: 2});
      expect(day.hasIncompleteData, isTrue);
      expect(day.isIncomplete(NutrientKey.energyKcal), isFalse);
      expect(day.targets?.energyKcal, 2000);
      expect(day.water.totalMl, 750);
      expect(day.water.entries.single.amountMl, 750);
    });

    test('parses entries with portion and with grams only', () {
      final entries = day.meals.single.entries;
      expect(entries.first.portion?.label, 'Taza');
      expect(entries.first.quantity, 1);
      expect(entries.first.nutrients.proteinG, isNull);
      expect(entries.first.food.source.isSynthetic, isTrue);
      expect(entries.last.portion, isNull);
      expect(entries.last.origin, EntryOrigin.manual);
    });

    test('orderedMeals always returns the four meals', () {
      expect(day.orderedMeals.map((m) => m.mealType), MealType.values);
      expect(day.orderedMeals[1].entries, isEmpty);
      expect(day.orderedMeals[1].totals.energyKcal, isNull);
    });

    test('targets may be null', () {
      final json = daySummaryJsonWithUnknowns()..['targets'] = null;
      expect(DaySummary.fromJson(json).targets, isNull);
    });
  });

  group('Food models', () {
    test('FoodDetail parses portions and nullable kcal', () {
      final food = FoodDetail.fromJson({
        'id': 'f',
        'name': 'Pan',
        'brand': null,
        'state': 'prepared',
        'source': {
          'code': 'OFF',
          'label': 'Open Food Facts',
          'reference': '123',
          'isSynthetic': false,
        },
        'energyKcalPer100g': null,
        'defaultPortion': null,
        'barcode': '779',
        'nutrientsPer100g': {'energyKcal': null, 'proteinG': 8},
        'portions': [
          {'id': 'p', 'label': 'Rebanada', 'grams': 25},
        ],
      });
      expect(food.energyKcalPer100g, isNull);
      expect(food.nutrientsPer100g.energyKcal, isNull);
      expect(food.portions.single.grams, 25);
      expect(food.source.code, 'OFF');
    });

    test('CreateFoodInput keeps unknown nutrients as null', () {
      final json = const CreateFoodInput(
        name: 'Torta',
        brand: '',
        nutrientsPer100g: Nutrients(energyKcal: 350),
      ).toJson();
      expect(json.containsKey('brand'), isFalse);
      expect((json['nutrientsPer100g'] as Map)['proteinG'], isNull);
      expect((json['nutrientsPer100g'] as Map)['energyKcal'], 350);
    });
  });

  group('Diary writes', () {
    test('portion amount serializes portionId + quantity', () {
      final json = const NewDiaryEntry(
        clientId: 'c',
        date: '2026-12-07',
        mealType: MealType.lunch,
        foodId: 'f',
        amount: PortionAmount(portionId: 'p', quantity: 1.5),
      ).toJson();
      expect(json, {
        'clientId': 'c',
        'date': '2026-12-07',
        'mealType': 'lunch',
        'foodId': 'f',
        'origin': 'search',
        'portionId': 'p',
        'quantity': 1.5,
      });
    });

    test('grams amount serializes grams only and ai origin wire name', () {
      final json = const NewDiaryEntry(
        clientId: 'c',
        date: '2026-12-07',
        mealType: MealType.snack,
        foodId: 'f',
        amount: GramsAmount(42),
        origin: EntryOrigin.aiText,
      ).toJson();
      expect(json['grams'], 42);
      expect(json.containsKey('portionId'), isFalse);
      expect(json['origin'], 'ai_text');
    });

    test('patch only includes provided fields', () {
      expect(const DiaryEntryPatch(amount: GramsAmount(10)).toJson(), {
        'grams': 10,
      });
      expect(const DiaryEntryPatch(mealType: MealType.dinner).toJson(), {
        'mealType': 'dinner',
      });
    });
  });

  group('Profile', () {
    test('ProfileInput uses API wire names', () {
      final json = const ProfileInput(
        birthDate: '1990-01-01',
        sex: Sex.female,
        heightCm: 165,
        weightKg: 60,
        activityLevel: ActivityLevel.veryActive,
        goal: Goal.lose,
        weeklyRateKg: 0.25,
        timezone: 'America/Argentina/Buenos_Aires',
      ).toJson();
      expect(json['activityLevel'], 'very_active');
      expect(json['weeklyRateKg'], 0.25);
    });

    test('weekly rate options depend on goal', () {
      expect(weeklyRateOptionsFor(Goal.lose), [0, 0.25, 0.5]);
      expect(weeklyRateOptionsFor(Goal.gain), [0, 0.25]);
      expect(weeklyRateOptionsFor(Goal.maintain), [0]);
    });

    test('ProfileResult parses warnings and unknown codes map to unknown', () {
      final r = ProfileResult.fromJson({
        'profile': null,
        'targets': testTargets.toJson(),
        'warnings': ['CONSULT_PROFESSIONAL', 'SOMETHING_NEW'],
      });
      expect(r.targets?.waterMl, 2000);
      expect(r.warnings.map(ProfileWarning.fromCode), [
        ProfileWarning.consultProfessional,
        ProfileWarning.unknown,
      ]);
    });
  });

  group('AppFailure', () {
    test('maps problem body', () {
      final f = AppFailure.fromResponse(422, {
        'type': 'about:blank',
        'title': 'Unprocessable',
        'status': 422,
        'code': 'UNDERAGE',
        'detail': 'Too young',
        'errors': [
          {'field': 'birthDate', 'message': 'min age'},
        ],
      });
      expect(f.kind, FailureKind.validation);
      expect(f.code, 'UNDERAGE');
      expect(f.fieldErrors.single.field, 'birthDate');
      expect(f.isRetryable, isFalse);
    });

    test('5xx is retryable, 404 is not', () {
      expect(AppFailure.fromResponse(503, null).isRetryable, isTrue);
      expect(AppFailure.fromResponse(404, null).kind, FailureKind.notFound);
    });
  });
}
