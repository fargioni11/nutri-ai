import type { Food, FoodPortion, FoodSourceCode } from '../../generated/prisma/client';
import { pickNutrients, toApiNutrients } from '../nutrition/nutrients';
import type { FoodDetail, FoodSource, FoodSummary } from './foods.schemas';

export type FoodWithPortions = Food & { portions: FoodPortion[] };

const SOURCE_LABELS: Record<FoodSourceCode, { es: string; en: string }> = {
  SYNTHETIC_DEMO: {
    es: 'Dato de demostración (no usar como referencia)',
    en: 'Demo data (not a reference)',
  },
  USDA_FDC: { es: 'USDA FoodData Central', en: 'USDA FoodData Central' },
  OFF: { es: 'Open Food Facts', en: 'Open Food Facts' },
  USER: { es: 'Creado por vos', en: 'Created by you' },
  RECIPE: {
    es: 'Tu receta (calculada con sus ingredientes)',
    en: 'Your recipe (calculated from its ingredients)',
  },
};

/** Lowercase, accent-free text used for search ("Plátano" → "platano"). */
export function normalizeSearch(text: string): string {
  return text
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}

const isEnglish = (locale: string) => locale.toLowerCase().startsWith('en');

export function toSource(food: Food, locale: string): FoodSource {
  const label = SOURCE_LABELS[food.sourceCode];
  return {
    code: food.sourceCode,
    label: isEnglish(locale) ? label.en : label.es,
    reference: food.sourceReference,
    isSynthetic: food.sourceCode === 'SYNTHETIC_DEMO',
  };
}

export function toPortion(p: FoodPortion, locale: string) {
  return {
    id: p.id,
    label: (isEnglish(locale) && p.labelEn) || p.label,
    grams: p.grams.toNumber(),
  };
}

export function foodName(food: Food, locale: string): string {
  return (isEnglish(locale) && food.nameEn) || food.name;
}

export function toFoodSummary(food: FoodWithPortions, locale: string): FoodSummary {
  const sorted = [...food.portions].sort((a, b) => a.sortOrder - b.sortOrder);
  const def = sorted.find((p) => p.isDefault) ?? sorted[0] ?? null;
  return {
    id: food.id,
    name: foodName(food, locale),
    brand: food.brand,
    state: food.state,
    source: toSource(food, locale),
    energyKcalPer100g:
      food.energyKcal === null ? null : food.energyKcal.toDecimalPlaces(0).toNumber(),
    defaultPortion: def ? toPortion(def, locale) : null,
  };
}

export function toFoodDetail(food: FoodWithPortions, locale: string): FoodDetail {
  return {
    ...toFoodSummary(food, locale),
    barcode: food.barcode,
    nutrientsPer100g: toApiNutrients(pickNutrients(food)),
    portions: [...food.portions]
      .sort((a, b) => a.sortOrder - b.sortOrder)
      .map((p) => toPortion(p, locale)),
  };
}
