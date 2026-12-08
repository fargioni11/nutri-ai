import { AppError } from '../../common/app-error';
import { Prisma } from '../../generated/prisma/client';
import {
  NUTRIENT_KEYS,
  scalePer100g,
  sumNutrients,
  type NutrientKey,
  type NutrientValues,
} from '../nutrition/nutrients';

const D = Prisma.Decimal;
type Decimal = Prisma.Decimal;

export const MAX_RECIPE_WEIGHT_G = 20000;
/** Cooked weight vs raw: water evaporation (≥ 0.1×) up to absorption, e.g. rice/pasta (≤ 4×). */
export const MIN_YIELD = new D('0.1');
export const MAX_YIELD = new D(4);

export interface IngredientForMath {
  grams: Decimal;
  per100g: NutrientValues;
}

export interface RecipeMath {
  rawWeightG: Decimal;
  finalWeightG: Decimal;
  portionGrams: Decimal;
  /** Nutrients each ingredient contributes (unknown stays null). */
  contributions: NutrientValues[];
  /** Known sums over all ingredients. */
  totals: NutrientValues;
  /** Per nutrient, how many ingredients lack a value. */
  unknown: Record<NutrientKey, number>;
  /** Null when ANY ingredient lacks the nutrient (ADR-0008: conservative). */
  per100g: NutrientValues;
  perPortion: NutrientValues;
}

/**
 * Deterministic recipe arithmetic (ADR-0003/0008). Per-100 g values are based on
 * the cooked weight when given, otherwise on the summed raw weight.
 */
export function computeRecipe(
  ingredients: IngredientForMath[],
  cookedWeightG: Decimal | null,
  servings: number,
): RecipeMath {
  if (ingredients.length === 0) throw new RangeError('A recipe needs ingredients');
  if (!Number.isInteger(servings) || servings < 1) throw new RangeError('servings must be >= 1');

  const rawWeightG = ingredients.reduce((s, i) => s.add(i.grams), new D(0));
  if (rawWeightG.gt(MAX_RECIPE_WEIGHT_G)) {
    throw new AppError(422, 'RECIPE_TOO_LARGE', 'Ingredients exceed 20 kg');
  }
  if (cookedWeightG !== null) {
    const ratio = cookedWeightG.div(rawWeightG);
    if (ratio.lt(MIN_YIELD) || ratio.gt(MAX_YIELD)) {
      throw new AppError(
        422,
        'YIELD_OUT_OF_RANGE',
        'Cooked weight must be between 0.1× and 4× the raw ingredients weight',
        [{ field: 'cookedWeightG', message: 'Out of range for the ingredients weight' }],
      );
    }
  }
  const finalWeightG = (cookedWeightG ?? rawWeightG).toDecimalPlaces(2, D.ROUND_HALF_UP);

  const contributions = ingredients.map((i) => scalePer100g(i.per100g, i.grams));
  const { totals, unknown } = sumNutrients(contributions);

  const per100g = {} as NutrientValues;
  for (const k of NUTRIENT_KEYS) {
    const total = totals[k];
    per100g[k] =
      unknown[k] > 0 || total === null
        ? null
        : total.div(finalWeightG).mul(100).toDecimalPlaces(3, D.ROUND_HALF_UP);
  }

  // Concentration sanity: water can evaporate, dry matter cannot.
  const macros = (['proteinG', 'carbsG', 'fatG'] as const).reduce(
    (s, k) => s.add(per100g[k] ?? 0),
    new D(0),
  );
  if (macros.gt(100)) {
    throw new AppError(
      422,
      'YIELD_OUT_OF_RANGE',
      'Cooked weight is lower than the dry matter of the ingredients',
      [{ field: 'cookedWeightG', message: 'Too low for these ingredients' }],
    );
  }

  const portionGrams = finalWeightG.div(servings).toDecimalPlaces(2, D.ROUND_HALF_UP);
  return {
    rawWeightG,
    finalWeightG,
    portionGrams,
    contributions,
    totals,
    unknown,
    per100g,
    perPortion: scalePer100g(per100g, portionGrams),
  };
}
