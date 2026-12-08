/// Retail barcode helpers (EAN-8, UPC-A, EAN-13, GTIN-14).
///
/// The API accepts 8–14 digits. A check digit is verified for 12–14 digit
/// codes; 8-digit codes may be EAN-8 or UPC-E (whose check digit needs
/// expansion), so they are only length-checked.
library;

enum BarcodeValidation { valid, invalidFormat, invalidCheckDigit }

/// Strips spaces and dashes typed or printed under the bars.
String normalizeBarcode(String input) => input.replaceAll(RegExp(r'[\s-]'), '');

BarcodeValidation validateBarcode(String code) {
  if (!RegExp(r'^\d{8,14}$').hasMatch(code)) {
    return BarcodeValidation.invalidFormat;
  }
  if (code.length < 12) {
    return code.length == 8
        ? BarcodeValidation.valid
        : BarcodeValidation.invalidFormat;
  }
  return gtinCheckDigitOk(code)
      ? BarcodeValidation.valid
      : BarcodeValidation.invalidCheckDigit;
}

/// GS1 mod-10: weights 3,1,3,… from the rightmost data digit.
bool gtinCheckDigitOk(String code) {
  final digits = code.codeUnits.map((c) => c - 48).toList();
  final check = digits.removeLast();
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    final fromRight = digits.length - 1 - i;
    sum += digits[i] * (fromRight.isEven ? 3 : 1);
  }
  return (10 - sum % 10) % 10 == check;
}
