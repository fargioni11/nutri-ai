import { Prisma } from '../../generated/prisma/client';
import type { NutrientKey } from '../nutrition/nutrients';

/**
 * Open Food Facts product → per-100 g nutrients. Data is ODbL: attribution is shown via
 * source label "Open Food Facts" and the product code as reference.
 * NOT exercised against the live API in this environment (host blocked by network policy).
 */
export interface OffProduct {
  code: string;
  name: string;
  brand: string | null;
  nutrients: Record<NutrientKey, Prisma.Decimal | null>;
  servingGrams: number | null;
}

const num = (v: unknown): number | null => {
  const n = typeof v === 'string' ? Number(v) : v;
  return typeof n === 'number' && Number.isFinite(n) && n >= 0 ? n : null;
};

export function parseOffProduct(json: unknown, locale: string): OffProduct | null {
  const root = json as { status?: number; code?: string; product?: Record<string, unknown> };
  const p = root?.product;
  if (root?.status !== 1 || !p || typeof root.code !== 'string') return null;
  const n = (p.nutriments ?? {}) as Record<string, unknown>;

  const kcal =
    num(n['energy-kcal_100g']) ??
    (num(n['energy-kj_100g']) !== null ? num(n['energy-kj_100g'])! / 4.184 : null);
  // Only trust products that declare energy per 100 g; others are incomplete.
  if (kcal === null || kcal > 900) return null;
  const sodiumG =
    num(n['sodium_100g']) ?? (num(n['salt_100g']) !== null ? num(n['salt_100g'])! / 2.5 : null);
  const d = (v: number | null, max: number) =>
    v === null || v > max ? null : new Prisma.Decimal(v).toDecimalPlaces(3);

  const lang = locale.slice(0, 2);
  const name =
    [p[`product_name_${lang}`], p.product_name, p.generic_name]
      .find((x): x is string => typeof x === 'string' && x.trim().length > 0)
      ?.trim() ?? null;
  if (!name) return null;
  const brands = typeof p.brands === 'string' ? p.brands.split(',')[0]?.trim() || null : null;

  return {
    code: root.code,
    name: name.slice(0, 120),
    brand: brands ? brands.slice(0, 80) : null,
    nutrients: {
      energyKcal: d(kcal, 900),
      proteinG: d(num(n['proteins_100g']), 100),
      carbsG: d(num(n['carbohydrates_100g']), 100),
      fatG: d(num(n['fat_100g']), 100),
      fiberG: d(num(n['fiber_100g']), 100),
      sugarG: d(num(n['sugars_100g']), 100),
      saturatedFatG: d(num(n['saturated-fat_100g']), 100),
      sodiumMg: sodiumG === null ? null : d(sodiumG * 1000, 40000),
    },
    servingGrams: (() => {
      const s = num(p.serving_quantity);
      return s !== null && s > 0 && s <= 2000 ? s : null;
    })(),
  };
}

export async function fetchOffProduct(
  barcode: string,
  opts: { baseUrl: string; userAgent: string; timeoutMs?: number; fetchImpl?: typeof fetch },
): Promise<unknown> {
  const url = `${opts.baseUrl}/api/v2/product/${encodeURIComponent(barcode)}.json?fields=code,product_name,product_name_es,product_name_en,generic_name,brands,nutriments,serving_quantity`;
  const res = await (opts.fetchImpl ?? fetch)(url, {
    headers: { 'user-agent': opts.userAgent, accept: 'application/json' },
    signal: AbortSignal.timeout(opts.timeoutMs ?? 5000),
  });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`OFF HTTP ${res.status}`);
  return res.json();
}
