import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/barcode/domain/barcode.dart';

void main() {
  group('validateBarcode', () {
    test('accepts valid EAN-13, UPC-A, GTIN-14 and 8-digit codes', () {
      for (final code in [
        '2000000000015', // seed EAN-13 (synthetic)
        '012345678905', // UPC-A
        '0012345678905', // same as EAN-13
        '00012345678905', // same as GTIN-14
        '96385074', // EAN-8
      ]) {
        expect(validateBarcode(code), BarcodeValidation.valid, reason: code);
      }
    });

    test('rejects wrong check digits', () {
      expect(
        validateBarcode('2000000000016'),
        BarcodeValidation.invalidCheckDigit,
      );
      expect(
        validateBarcode('012345678901'),
        BarcodeValidation.invalidCheckDigit,
      );
    });

    test('rejects bad formats and lengths', () {
      for (final code in [
        '',
        '1234567',
        '123456789',
        '12345678901',
        'abc12345',
        '123456789012345',
      ]) {
        expect(
          validateBarcode(code),
          BarcodeValidation.invalidFormat,
          reason: code,
        );
      }
    });
  });

  test('normalizeBarcode strips spaces and dashes', () {
    expect(normalizeBarcode(' 7 790001-234568 '), '7790001234568');
  });
}
