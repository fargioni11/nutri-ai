import { Prisma } from '../../generated/prisma/client';
import {
  pickNutrients,
  resolveGrams,
  scalePer100g,
  sumNutrients,
  toApiNutrients,
} from './nutrients';

const D = Prisma.Decimal;

describe('nutrient arithmetic', () => {
  const rice = pickNutrients({
    energyKcal: new D('130'),
    proteinG: new D('2.7'),
    carbsG: new D('28.2'),
    fatG: new D('0.3'),
    fiberG: null,
  });

  it('scales per-100g values deterministically with decimals', () => {
    const r = scalePer100g(rice, new D('150'));
    expect(r.energyKcal?.toString()).toBe('195');
    expect(r.proteinG?.toString()).toBe('4.05');
    expect(r.carbsG?.toString()).toBe('42.3');
  });

  it('avoids binary floating point drift (0.1 + 0.2 class errors)', () => {
    const f = pickNutrients({ fatG: new D('0.1') });
    const sum = sumNutrients([
      scalePer100g(f, new D(100)),
      scalePer100g(pickNutrients({ fatG: new D('0.2') }), new D(100)),
    ]);
    expect(sum.totals.fatG?.toString()).toBe('0.3');
  });

  it('keeps unknown nutrients as null, never zero', () => {
    const r = scalePer100g(rice, new D('100'));
    expect(r.fiberG).toBeNull();
    expect(toApiNutrients(r).fiberG).toBeNull();
  });

  it('rejects negative grams', () => {
    expect(() => scalePer100g(rice, new D(-1))).toThrow(RangeError);
  });

  it('resolves grams from portion × quantity', () => {
    expect(resolveGrams({ portionGrams: new D('42.5'), quantity: new D('1.5') }).toString()).toBe(
      '63.75',
    );
    expect(resolveGrams({ grams: new D('10.005') }).toString()).toBe('10.01');
    expect(() => resolveGrams({})).toThrow(RangeError);
  });

  it('sums partially known nutrients and counts unknowns', () => {
    const a = pickNutrients({ energyKcal: new D(100), fiberG: new D(2) });
    const b = pickNutrients({ energyKcal: new D(50), fiberG: null });
    const c = pickNutrients({ energyKcal: new D(25), sugarG: null });
    const { totals, unknown } = sumNutrients([a, b, c]);
    expect(totals.energyKcal?.toString()).toBe('175');
    expect(totals.fiberG?.toString()).toBe('2');
    expect(unknown.fiberG).toBe(2);
    expect(totals.sugarG).toBeNull();
    expect(unknown.sugarG).toBe(3);
  });

  it('returns zero totals for an empty day', () => {
    const { totals, unknown } = sumNutrients([]);
    expect(totals.energyKcal?.toString()).toBe('0');
    expect(unknown.energyKcal).toBe(0);
  });

  it('rounds output per nutrient precision', () => {
    const api = toApiNutrients(
      pickNutrients({ energyKcal: new D('194.5'), proteinG: new D('4.05') }),
    );
    expect(api.energyKcal).toBe(195);
    expect(api.proteinG).toBe(4.1);
  });
});
