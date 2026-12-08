import { fetchOffProduct, parseOffProduct } from './open-food-facts';

const sample = {
  status: 1,
  code: '7790000000001',
  product: {
    product_name: 'Galletitas',
    product_name_es: 'Galletitas de agua',
    brands: 'Marca X, Otra',
    serving_quantity: '25',
    nutriments: {
      'energy-kcal_100g': 420,
      proteins_100g: 10,
      carbohydrates_100g: 70,
      fat_100g: '11',
      salt_100g: 1.5,
      'saturated-fat_100g': 4,
    },
  },
};

describe('Open Food Facts parsing', () => {
  it('maps per-100 g nutrients, localized name, brand and serving', () => {
    const p = parseOffProduct(sample, 'es-AR')!;
    expect(p.name).toBe('Galletitas de agua');
    expect(p.brand).toBe('Marca X');
    expect(p.servingGrams).toBe(25);
    expect(p.nutrients.energyKcal?.toString()).toBe('420');
    expect(p.nutrients.fatG?.toString()).toBe('11');
    expect(p.nutrients.sodiumMg?.toString()).toBe('600'); // salt 1.5 g / 2.5 → 0.6 g sodium
  });

  it('keeps missing nutrients unknown, never zero', () => {
    const p = parseOffProduct(sample, 'es-AR')!;
    expect(p.nutrients.fiberG).toBeNull();
    expect(p.nutrients.sugarG).toBeNull();
  });

  it('converts kJ when kcal is missing and rejects implausible or incomplete products', () => {
    const kj = {
      ...sample,
      product: { ...sample.product, nutriments: { 'energy-kj_100g': 418.4 } },
    };
    expect(parseOffProduct(kj, 'en')!.nutrients.energyKcal?.toString()).toBe('100');
    expect(
      parseOffProduct({ ...sample, product: { ...sample.product, nutriments: {} } }, 'es'),
    ).toBeNull();
    expect(
      parseOffProduct(
        { ...sample, product: { ...sample.product, nutriments: { 'energy-kcal_100g': 5000 } } },
        'es',
      ),
    ).toBeNull();
    expect(parseOffProduct({ status: 0 }, 'es')).toBeNull();
    const bad = {
      ...sample,
      product: { ...sample.product, nutriments: { 'energy-kcal_100g': 100, proteins_100g: -5 } },
    };
    expect(parseOffProduct(bad, 'es')!.nutrients.proteinG).toBeNull();
  });

  it('requests only needed fields with a User-Agent and maps 404 to null', async () => {
    const calls: { url: string; init: RequestInit }[] = [];
    const impl = ((url: string, init: RequestInit) => {
      calls.push({ url, init });
      return Promise.resolve(new Response('{}', { status: 404 }));
    }) as unknown as typeof fetch;
    await expect(
      fetchOffProduct('123', { baseUrl: 'https://off.test', userAgent: 'UA/1', fetchImpl: impl }),
    ).resolves.toBeNull();
    expect(calls[0]!.url).toMatch(/^https:\/\/off\.test\/api\/v2\/product\/123\.json\?fields=/);
    expect((calls[0]!.init.headers as Record<string, string>)['user-agent']).toBe('UA/1');
  });
});
