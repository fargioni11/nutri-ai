import { join } from 'node:path';
import { parseCsvRecord } from './csv';
import { loadFdcFoods } from './usda-fdc';

const FIXTURES = join(__dirname, '../../../../test/fixtures/fdc');

describe('CSV parsing', () => {
  it('handles quotes, escaped quotes and commas', () => {
    expect(parseCsvRecord('"a","b ""c"", d",,e')).toEqual(['a', 'b "c", d', '', 'e']);
  });
});

describe('USDA FDC importer', () => {
  it('maps foundation/SR legacy foods, energy fallback and unknowns, skips the rest', async () => {
    const foods = await loadFdcFoods(FIXTURES);
    const byId = new Map(foods.map((f) => [f.fdcId, f]));
    expect([...byId.keys()].sort()).toEqual(['1001', '1004']); // no energy / branded skipped

    const rice = byId.get('1001')!;
    expect(rice.description).toBe('Rice, white, cooked, "enriched", with salt');
    expect(rice.nutrients).toMatchObject({
      energyKcal: 129,
      proteinG: 2.67,
      carbsG: 28,
      fatG: 0.28,
      sodiumMg: 1,
    });
    expect(rice.nutrients.fiberG).toBeNull(); // empty amount = not reported, not zero
    expect(rice.nutrients.sugarG).toBeNull();
    expect(rice.portions).toEqual([{ label: '1 cup', grams: 158 }]);

    const oil = byId.get('1004')!;
    expect(oil.description).toBe('Oil, olive,\nextra virgin'); // multi-line quoted field
    expect(oil.nutrients.energyKcal).toBe(884); // 1008 preferred over 2047
    expect(oil.portions).toEqual([{ label: '1 tablespoon', grams: 13.5 }]);
  });
});
