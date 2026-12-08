import { Prisma } from '../../generated/prisma/client';

const D = Prisma.Decimal;
type Decimal = Prisma.Decimal;

export const NUTRIENT_KEYS = [
  'energyKcal',
  'proteinG',
  'carbsG',
  'fatG',
  'fiberG',
  'sugarG',
  'saturatedFatG',
  'sodiumMg',
] as const;

export type NutrientKey = (typeof NUTRIENT_KEYS)[number];

/** Exact decimal values; null = unknown (never coerced to zero). */
export type NutrientValues = Record<NutrientKey, Decimal | null>;
/** API representation. */
export type Nutrients = Record<NutrientKey, number | null>;

const OUTPUT_DECIMALS: Record<NutrientKey, number> = {
  energyKcal: 0,
  proteinG: 1,
  carbsG: 1,
  fatG: 1,
  fiberG: 1,
  sugarG: 1,
  saturatedFatG: 1,
  sodiumMg: 0,
};

export function pickNutrients(
  source: Partial<Record<NutrientKey, Decimal | null>>,
): NutrientValues {
  const out = {} as NutrientValues;
  for (const k of NUTRIENT_KEYS) out[k] = source[k] ?? null;
  return out;
}

/** Nutrients for `grams` of a food given its per-100 g values. Unknown stays unknown. */
export function scalePer100g(per100g: NutrientValues, grams: Decimal): NutrientValues {
  if (grams.isNegative() || !grams.isFinite()) throw new RangeError('grams must be >= 0');
  const factor = grams.div(100);
  const out = {} as NutrientValues;
  for (const k of NUTRIENT_KEYS) {
    const v = per100g[k];
    // Persist with the column scale (3 decimals) using banker-safe half-up rounding.
    out[k] = v === null ? null : v.mul(factor).toDecimalPlaces(3, D.ROUND_HALF_UP);
  }
  return out;
}

/** Grams resolved from a portion × quantity or from explicit grams. */
export function resolveGrams(input: {
  grams?: Decimal;
  portionGrams?: Decimal;
  quantity?: Decimal;
}): Decimal {
  if (input.grams !== undefined) return input.grams.toDecimalPlaces(2, D.ROUND_HALF_UP);
  if (input.portionGrams !== undefined && input.quantity !== undefined) {
    return input.portionGrams.mul(input.quantity).toDecimalPlaces(2, D.ROUND_HALF_UP);
  }
  throw new RangeError('Either grams or portion+quantity is required');
}

export interface NutrientSum {
  totals: NutrientValues;
  /** Per nutrient, how many items lacked a value (sum of known values underestimates). */
  unknown: Record<NutrientKey, number>;
}

/**
 * Sums items. A total is null only if no item knows the nutrient; partial knowledge
 * yields the known sum plus a non-zero unknown count so the UI can flag it.
 */
export function sumNutrients(items: NutrientValues[]): NutrientSum {
  const totals = {} as NutrientValues;
  const unknown = {} as Record<NutrientKey, number>;
  for (const k of NUTRIENT_KEYS) {
    let sum: Decimal | null = null;
    let missing = 0;
    for (const item of items) {
      const v = item[k];
      if (v === null) missing += 1;
      else sum = (sum ?? new D(0)).add(v);
    }
    totals[k] = items.length === 0 ? new D(0) : sum;
    unknown[k] = missing;
  }
  return { totals, unknown };
}

export function toApiNutrients(values: NutrientValues): Nutrients {
  const out = {} as Nutrients;
  for (const k of NUTRIENT_KEYS) {
    const v = values[k];
    out[k] = v === null ? null : v.toDecimalPlaces(OUTPUT_DECIMALS[k], D.ROUND_HALF_UP).toNumber();
  }
  return out;
}

export function decimalOrNull(v: number | null | undefined): Decimal | null {
  return v === null || v === undefined ? null : new D(v);
}
