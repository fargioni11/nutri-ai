const GTIN_LENGTHS = [8, 12, 13, 14] as const;

/**
 * Equivalent GTIN spellings of a scanned code. A UPC-A (12 digits) is the same
 * product as the EAN-13 with a leading zero (and the zero-padded GTIN-14), so a
 * lookup must match any of them. Input is already validated as 8–14 digits.
 */
export function barcodeVariants(code: string): string[] {
  const core = code.replace(/^0+/, '');
  const variants = new Set<string>([code]);
  if (core.length === 0) return [code];
  for (const len of GTIN_LENGTHS) {
    if (core.length <= len) variants.add(core.padStart(len, '0'));
  }
  return [...variants];
}
