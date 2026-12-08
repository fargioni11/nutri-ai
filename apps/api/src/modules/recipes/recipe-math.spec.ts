import { AppError } from '../../common/app-error';
import { Prisma } from '../../generated/prisma/client';
import { pickNutrients, toApiNutrients } from '../nutrition/nutrients';
import { computeRecipe } from './recipe-math';

const D = Prisma.Decimal;
const n = (v: Record<string, number | null>) =>
  pickNutrients(
    Object.fromEntries(Object.entries(v).map(([k, x]) => [k, x === null ? null : new D(x)])),
  );

// Rice (raw) has no sugar data; chicken knows everything.
const rawRice = n({
  energyKcal: 360,
  proteinG: 7,
  carbsG: 79,
  fatG: 0.6,
  fiberG: 1.3,
  sugarG: null,
  saturatedFatG: 0.2,
  sodiumMg: 5,
});
const chicken = n({
  energyKcal: 165,
  proteinG: 31,
  carbsG: 0,
  fatG: 3.6,
  fiberG: 0,
  sugarG: 0,
  saturatedFatG: 1,
  sodiumMg: 74,
});
const ingredients = [
  { grams: new D(200), per100g: rawRice },
  { grams: new D(100), per100g: chicken },
];

describe('computeRecipe', () => {
  it('uses the cooked weight for per-100 g values (water absorbed)', () => {
    const r = computeRecipe(ingredients, new D(600), 3);
    expect(r.rawWeightG.toNumber()).toBe(300);
    expect(r.finalWeightG.toNumber()).toBe(600);
    expect(r.portionGrams.toNumber()).toBe(200);
    // 200 g × 3.6 + 165 = 885 kcal in 600 g.
    expect(r.totals.energyKcal!.toNumber()).toBe(885);
    expect(r.per100g.energyKcal!.toNumber()).toBe(147.5);
    expect(r.per100g.proteinG!.toNumber()).toBe(7.5); // 45 g / 600 g
    expect(toApiNutrients(r.perPortion).energyKcal).toBe(295);
    expect(toApiNutrients(r.perPortion).proteinG).toBe(15);
  });

  it('without cooked weight uses the raw sum; energy per serving is invariant', () => {
    const raw = computeRecipe(ingredients, null, 3);
    const cooked = computeRecipe(ingredients, new D(600), 3);
    expect(raw.finalWeightG.toNumber()).toBe(300);
    expect(raw.per100g.energyKcal!.toNumber()).toBe(295);
    expect(raw.perPortion.energyKcal!.toNumber()).toBe(cooked.perPortion.energyKcal!.toNumber());
  });

  it('propagates unknown: any ingredient without a nutrient ⇒ null per 100 g, counted', () => {
    const r = computeRecipe(ingredients, null, 2);
    expect(r.per100g.sugarG).toBeNull();
    expect(r.perPortion.sugarG).toBeNull();
    expect(r.unknown.sugarG).toBe(1);
    // Known part is still reported for transparency.
    expect(r.totals.sugarG!.toNumber()).toBe(0);
    expect(r.unknown.energyKcal).toBe(0);
  });

  it('per-ingredient contributions are scaled from per-100 g values', () => {
    const r = computeRecipe(ingredients, null, 1);
    expect(r.contributions[0]!.energyKcal!.toNumber()).toBe(720);
    expect(r.contributions[0]!.sugarG).toBeNull();
    expect(r.contributions[1]!.proteinG!.toNumber()).toBe(31);
  });

  it('keeps decimal precision (no float drift)', () => {
    const r = computeRecipe(
      [
        { grams: new D('0.1'), per100g: chicken },
        { grams: new D('0.2'), per100g: chicken },
      ],
      null,
      1,
    );
    expect(r.rawWeightG.toString()).toBe('0.3');
    expect(r.per100g.energyKcal!.toNumber()).toBe(165);
  });

  it.each([
    ['too much evaporation', new D(20)],
    ['too much absorption', new D(1300)],
  ])('rejects implausible yields: %s', (_label, cooked) => {
    expect(() => computeRecipe(ingredients, cooked, 2)).toThrow(
      expect.objectContaining({ code: 'YIELD_OUT_OF_RANGE' }),
    );
  });

  it('rejects a cooked weight below the dry matter (macros > 100 g/100 g)', () => {
    const sugar = n({
      energyKcal: 387,
      proteinG: 0,
      carbsG: 100,
      fatG: 0,
      fiberG: 0,
      sugarG: 100,
      saturatedFatG: 0,
      sodiumMg: 0,
    });
    const water = n({
      energyKcal: 0,
      proteinG: 0,
      carbsG: 0,
      fatG: 0,
      fiberG: 0,
      sugarG: 0,
      saturatedFatG: 0,
      sodiumMg: 0,
    });
    // 300 g sugar + 700 g water reduced to 200 g: ratio 0.2 is allowed, but 150 g carbs/100 g is not.
    expect(() =>
      computeRecipe(
        [
          { grams: new D(300), per100g: sugar },
          { grams: new D(700), per100g: water },
        ],
        new D(200),
        1,
      ),
    ).toThrow(AppError);
  });

  it('rejects recipes over 20 kg', () => {
    expect(() =>
      computeRecipe(
        Array.from({ length: 5 }, () => ({ grams: new D(5000), per100g: chicken })),
        null,
        1,
      ),
    ).toThrow(expect.objectContaining({ code: 'RECIPE_TOO_LARGE' }));
  });
});
