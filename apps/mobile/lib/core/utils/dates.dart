/// Calendar-date helpers. API dates are `YYYY-MM-DD` in the user's local day;
/// we only ever use local midnight [DateTime]s and never UTC conversions.
library;

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Formats a calendar date as `YYYY-MM-DD`.
String toApiDate(DateTime value) {
  final y = value.year.toString().padLeft(4, '0');
  final m = value.month.toString().padLeft(2, '0');
  final d = value.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses `YYYY-MM-DD` into a local-midnight [DateTime].
/// Throws [FormatException] on malformed input.
DateTime parseApiDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) throw FormatException('Invalid date', value);
  final y = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final d = int.parse(match.group(3)!);
  final result = DateTime(y, m, d);
  if (result.year != y || result.month != m || result.day != d) {
    throw FormatException('Invalid date', value);
  }
  return result;
}

DateTime? tryParseApiDate(String? value) {
  if (value == null) return null;
  try {
    return parseApiDate(value);
  } on FormatException {
    return null;
  }
}

/// Adds calendar days (DST-safe: uses the y/m/d constructor, not Duration).
DateTime addDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Shifts an API date string by [days].
String shiftApiDate(String date, int days) =>
    toApiDate(addDays(parseApiDate(date), days));

/// Monday of the week containing [value] (ISO week, local calendar).
DateTime startOfWeek(DateTime value) =>
    addDays(dateOnly(value), -(value.weekday - DateTime.monday));
