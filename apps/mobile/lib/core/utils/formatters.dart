import 'package:intl/intl.dart';

/// Placeholder shown for unknown (null) values. Never render unknown as 0.
const unknownValue = '—';

/// Formats a nullable amount. `null` ⇒ [unknownValue].
String formatAmount(num? value, String locale, {int maxDecimals = 0}) {
  if (value == null) return unknownValue;
  final format = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = maxDecimals;
  return format.format(value);
}

String formatKcal(num? value, String locale) => formatAmount(value, locale);

String formatGrams(num? value, String locale) =>
    formatAmount(value, locale, maxDecimals: 1);
