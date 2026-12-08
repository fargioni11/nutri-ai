import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/health_data/domain/weight_import.dart';
import 'package:nutri_ai/features/weight/domain/weight.dart';

void main() {
  final today = DateTime(2026, 12, 7);
  WeightSample s(int day, int hour, double kg, {int month = 12}) =>
      WeightSample(at: DateTime(2026, month, day, hour), kg: kg);

  test(
    'keeps the latest sample per day, newest day first, rounded to 0.01',
    () {
      final plan = planWeightImport(
        samples: [s(5, 8, 65.0), s(5, 21, 64.6789), s(6, 7, 64.4)],
        existing: const [],
        today: today,
      );
      expect(plan.candidates.map((c) => (c.date, c.kg)), [
        ('2026-12-06', 64.4),
        ('2026-12-05', 64.68),
      ]);
      expect(plan.candidates.every((c) => c.selectedByDefault), isTrue);
    },
  );

  test(
    'matching app values are skipped; different ones are not preselected',
    () {
      final plan = planWeightImport(
        samples: [s(5, 8, 64.5), s(6, 8, 63.9)],
        existing: const [
          WeightEntry(id: 'a', date: '2026-12-05', weightKg: 64.5),
          WeightEntry(id: 'b', date: '2026-12-06', weightKg: 64.2),
        ],
        today: today,
      );
      expect(plan.alreadyInApp, 1);
      final c = plan.candidates.single;
      expect(
        (c.date, c.kg, c.existingKg, c.selectedByDefault),
        ('2026-12-06', 63.9, 64.2, false),
      );
    },
  );

  test('out-of-range and outside-the-window samples are not imported', () {
    final plan = planWeightImport(
      samples: [
        s(5, 8, 20),
        s(5, 9, 450),
        s(5, 10, double.nan),
        s(6, 8, 70, month: 10), // older than 30 days
        s(8, 8, 70), // tomorrow
        s(7, 8, 70),
      ],
      existing: const [],
      today: today,
    );
    expect(plan.outOfRange, 3);
    expect(plan.candidates.single.date, '2026-12-07');
  });
}
