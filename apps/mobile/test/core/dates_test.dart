import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/utils/dates.dart';

void main() {
  group('toApiDate', () {
    test('pads month and day', () {
      expect(toApiDate(DateTime(2026, 1, 5)), '2026-01-05');
    });

    test('ignores time of day', () {
      expect(toApiDate(DateTime(2026, 12, 7, 23, 59, 59)), '2026-12-07');
    });
  });

  group('parseApiDate', () {
    test('parses to local midnight', () {
      final d = parseApiDate('2026-03-09');
      expect(d, DateTime(2026, 3, 9));
      expect(d.isUtc, isFalse);
    });

    test('rejects malformed and impossible dates', () {
      expect(() => parseApiDate('2026-3-9'), throwsFormatException);
      expect(() => parseApiDate('2026-02-30'), throwsFormatException);
      expect(tryParseApiDate('nope'), isNull);
      expect(tryParseApiDate(null), isNull);
    });

    test('round-trips', () {
      expect(toApiDate(parseApiDate('2028-02-29')), '2028-02-29');
    });
  });

  group('addDays / shiftApiDate', () {
    test('crosses month and year boundaries', () {
      expect(shiftApiDate('2026-12-31', 1), '2027-01-01');
      expect(shiftApiDate('2026-03-01', -1), '2026-02-28');
    });

    test('is calendar based (DST safe)', () {
      // Adding days never changes the time component away from midnight.
      var d = DateTime(2026, 1, 1);
      for (var i = 0; i < 365; i++) {
        d = addDays(d, 1);
        expect(d.hour, 0);
      }
      expect(toApiDate(d), '2027-01-01');
    });

    test('isSameDay and dateOnly', () {
      expect(
        isSameDay(DateTime(2026, 5, 1, 8), DateTime(2026, 5, 1, 22)),
        isTrue,
      );
      expect(isSameDay(DateTime(2026, 5, 1), DateTime(2026, 5, 2)), isFalse);
      expect(dateOnly(DateTime(2026, 5, 1, 13, 4)), DateTime(2026, 5, 1));
    });
  });
}
