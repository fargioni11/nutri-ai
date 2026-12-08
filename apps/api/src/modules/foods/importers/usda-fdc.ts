import { join } from 'node:path';
import type { NutrientKey } from '../../nutrition/nutrients';
import { readCsv } from './csv';

/**
 * USDA FoodData Central (public domain / CC0) CSV importer for "Foundation" and
 * "SR Legacy" downloads. Nutrient ids per FDC nutrient.csv. Energy prefers kcal (1008),
 * then Atwater general (2047) and specific (2048) factors used by Foundation Foods.
 */
export const FDC_NUTRIENTS: Record<Exclude<NutrientKey, 'energyKcal'>, number> = {
  proteinG: 1003,
  fatG: 1004,
  carbsG: 1005,
  fiberG: 1079,
  sugarG: 2000,
  saturatedFatG: 1258,
  sodiumMg: 1093,
};
export const FDC_ENERGY_IDS = [1008, 2047, 2048] as const;
const DATA_TYPES = new Set(['foundation_food', 'sr_legacy_food']);
const MAX: Record<NutrientKey, number> = {
  energyKcal: 900,
  proteinG: 100,
  carbsG: 100,
  fatG: 100,
  fiberG: 100,
  sugarG: 100,
  saturatedFatG: 100,
  sodiumMg: 40000,
};

export interface FdcFood {
  fdcId: string;
  description: string;
  nutrients: Record<NutrientKey, number | null>;
  portions: { label: string; grams: number }[];
}

export async function loadFdcFoods(dir: string): Promise<FdcFood[]> {
  const foods = new Map<
    string,
    { description: string; values: Map<number, number>; portions: FdcFood['portions'] }
  >();
  for await (const row of readCsv(join(dir, 'food.csv'))) {
    if (DATA_TYPES.has(row.data_type ?? '') && row.fdc_id && row.description) {
      foods.set(row.fdc_id, {
        description: row.description.trim(),
        values: new Map(),
        portions: [],
      });
    }
  }
  const wanted = new Set<number>([...Object.values(FDC_NUTRIENTS), ...FDC_ENERGY_IDS]);
  for await (const row of readCsv(join(dir, 'food_nutrient.csv'))) {
    const f = foods.get(row.fdc_id ?? '');
    const id = Number(row.nutrient_id);
    const amount = Number(row.amount);
    // Empty amount means "not reported": stays unknown (never zero).
    if (f && wanted.has(id) && row.amount !== '' && Number.isFinite(amount) && amount >= 0)
      f.values.set(id, amount);
  }
  const units = new Map<string, string>();
  try {
    for await (const row of readCsv(join(dir, 'measure_unit.csv')))
      units.set(row.id ?? '', row.name ?? '');
  } catch {
    /* optional file */
  }
  try {
    for await (const row of readCsv(join(dir, 'food_portion.csv'))) {
      const f = foods.get(row.fdc_id ?? '');
      const grams = Number(row.gram_weight);
      if (!f || !Number.isFinite(grams) || grams <= 0 || grams > 5000 || f.portions.length >= 6)
        continue;
      const unit = units.get(row.measure_unit_id ?? '');
      const label = [
        row.amount,
        unit && unit !== 'undetermined' ? unit : '',
        row.portion_description || row.modifier,
      ]
        .filter(Boolean)
        .join(' ')
        .trim();
      if (label) f.portions.push({ label: label.slice(0, 60), grams });
    }
  } catch {
    /* optional file */
  }

  const out: FdcFood[] = [];
  for (const [fdcId, f] of foods) {
    const energyId = FDC_ENERGY_IDS.find((id) => f.values.has(id));
    const nutrients = { energyKcal: energyId ? f.values.get(energyId)! : null } as Record<
      NutrientKey,
      number | null
    >;
    for (const [k, id] of Object.entries(FDC_NUTRIENTS) as [
      Exclude<NutrientKey, 'energyKcal'>,
      number,
    ][]) {
      nutrients[k] = f.values.get(id) ?? null;
    }
    for (const k of Object.keys(nutrients) as NutrientKey[]) {
      const v = nutrients[k];
      if (v !== null && v > MAX[k]) nutrients[k] = null;
    }
    if (nutrients.energyKcal === null) continue; // unusable for logging without energy
    out.push({ fdcId, description: f.description.slice(0, 120), nutrients, portions: f.portions });
  }
  return out;
}
