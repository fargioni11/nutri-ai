import { barcodeVariants } from './barcode';

describe('barcodeVariants', () => {
  it('maps UPC-A to its EAN-13 and GTIN-14 spellings', () => {
    expect(barcodeVariants('012345678905').sort()).toEqual(
      ['012345678905', '0012345678905', '00012345678905'].sort(),
    );
  });

  it('maps a zero-led EAN-13 back to UPC-A', () => {
    expect(barcodeVariants('0012345678905')).toContain('012345678905');
  });

  it('keeps a regular EAN-13 unchanged (plus GTIN-14)', () => {
    expect(barcodeVariants('7790001234561').sort()).toEqual(
      ['7790001234561', '07790001234561'].sort(),
    );
  });

  it('keeps EAN-8 and pads it as GTIN', () => {
    const v = barcodeVariants('96385074');
    expect(v).toContain('96385074');
    expect(v).toContain('000096385074');
  });

  it('does not explode on all-zero input', () => {
    expect(barcodeVariants('00000000')).toEqual(['00000000']);
  });
});
