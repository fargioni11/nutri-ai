import 'package:nutri_ai/core/models/meal_type.dart';
import 'package:nutri_ai/core/models/nutrients.dart';
import 'package:nutri_ai/core/models/targets.dart';
import 'package:nutri_ai/features/auth/domain/user.dart';
import 'package:nutri_ai/features/diary/domain/diary_models.dart';
import 'package:nutri_ai/features/foods/domain/food.dart';

const demoSource = FoodSource(
  code: 'SYNTHETIC_DEMO',
  label: 'Datos demo',
  isSynthetic: true,
);

const testTargets = Targets(
  energyKcal: 2000,
  proteinG: 120,
  carbsG: 220,
  fatG: 70,
  fiberG: 28,
  waterMl: 2000,
  method: 'mifflin_st_jeor_v1',
  minimumApplied: false,
);

const testUser = User(
  id: 'u1',
  email: 'ana@example.com',
  displayName: 'Ana',
  locale: 'es-AR',
  onboardingCompleted: true,
);

const appleFood = FoodDetail(
  id: 'food-apple',
  name: 'Manzana',
  brand: null,
  state: 'raw',
  source: demoSource,
  energyKcalPer100g: 52,
  defaultPortion: Portion(id: 'p-medium', label: 'Mediana', grams: 180),
  nutrientsPer100g: Nutrients(
    energyKcal: 52,
    proteinG: 0.3,
    carbsG: 14,
    fatG: 0.2,
    fiberG: 2.4,
    sugarG: 10,
    saturatedFatG: null,
    sodiumMg: 1,
  ),
  portions: [
    Portion(id: 'p-medium', label: 'Mediana', grams: 180),
    Portion(id: 'p-small', label: 'Chica', grams: 120),
  ],
);

DiaryEntry entryFixture({
  String id = 'e1',
  MealType meal = MealType.breakfast,
  String name = 'Manzana',
  num grams = 180,
  Nutrients nutrients = const Nutrients(
    energyKcal: 94,
    proteinG: 0.5,
    carbsG: 25,
    fatG: 0.4,
  ),
  String date = '2026-12-07',
}) => DiaryEntry(
  id: id,
  clientId: 'c-$id',
  date: date,
  mealType: meal,
  origin: EntryOrigin.search,
  food: EntryFood(id: 'food-$id', name: name, source: demoSource),
  grams: grams,
  nutrients: nutrients,
  createdAt: DateTime.utc(2026, 12, 7, 12),
);

/// A day where fiber is unknown for every entry (total null) and protein is
/// missing for one entry (unknown count > 0).
Map<String, dynamic> daySummaryJsonWithUnknowns({String date = '2026-12-07'}) =>
    {
      'date': date,
      'targets': testTargets.toJson(),
      'totals': {
        'energyKcal': 650,
        'proteinG': 30,
        'carbsG': 80,
        'fatG': 20,
        'fiberG': null,
        'sugarG': null,
        'saturatedFatG': null,
        'sodiumMg': null,
      },
      'unknown': {'proteinG': 1, 'fiberG': 2, 'energyKcal': 0},
      'meals': [
        {
          'mealType': 'breakfast',
          'totals': {
            'energyKcal': 650,
            'proteinG': 30,
            'carbsG': 80,
            'fatG': 20,
            'fiberG': null,
            'sugarG': null,
            'saturatedFatG': null,
            'sodiumMg': null,
          },
          'entries': [
            {
              'id': 'e1',
              'clientId': 'c1',
              'date': date,
              'mealType': 'breakfast',
              'origin': 'search',
              'food': {
                'id': 'f1',
                'name': 'Avena',
                'brand': 'Marca Demo',
                'source': demoSource.toJson(),
              },
              'grams': 80,
              'portion': {'id': 'p1', 'label': 'Taza', 'grams': 80},
              'quantity': 1,
              'nutrients': {
                'energyKcal': 300,
                'proteinG': null,
                'carbsG': 50,
                'fatG': 6,
                'fiberG': null,
                'sugarG': null,
                'saturatedFatG': null,
                'sodiumMg': null,
              },
              'createdAt': '2026-12-07T11:00:00.000Z',
            },
            {
              'id': 'e2',
              'clientId': 'c2',
              'date': date,
              'mealType': 'breakfast',
              'origin': 'manual',
              'food': {
                'id': 'f2',
                'name': 'Yogur',
                'brand': null,
                'source': {
                  'code': 'USER',
                  'label': 'Propio',
                  'reference': null,
                  'isSynthetic': false,
                },
              },
              'grams': 200,
              'portion': null,
              'quantity': null,
              'nutrients': {
                'energyKcal': 350,
                'proteinG': 30,
                'carbsG': 30,
                'fatG': 14,
                'fiberG': null,
                'sugarG': null,
                'saturatedFatG': null,
                'sodiumMg': null,
              },
              'createdAt': '2026-12-07T11:05:00.000Z',
            },
          ],
        },
      ],
      'water': {
        'totalMl': 750,
        'targetMl': 2000,
        'entries': [
          {
            'id': 'w1',
            'clientId': 'cw1',
            'amountMl': 750,
            'createdAt': '2026-12-07T10:00:00.000Z',
          },
        ],
      },
    };
