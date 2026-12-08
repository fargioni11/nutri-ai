import { Prisma } from '../../generated/prisma/client';
import { plannedGrams, shoppingTotals } from './plan.service';

const D = Prisma.Decimal;

describe('plannedGrams', () => {
  it('follows the current portion size × quantity', () => {
    expect(
      plannedGrams({
        grams: new D(100),
        quantity: new D(1.5),
        portion: { grams: new D(120) },
      }).toNumber(),
    ).toBe(180);
  });
  it('falls back to the saved grams without a portion', () => {
    expect(plannedGrams({ grams: new D(250), quantity: new D(2), portion: null }).toNumber()).toBe(
      250,
    );
  });
});

describe('shoppingTotals', () => {
  const recipe = {
    cookedWeightG: null,
    ingredients: [
      { foodId: 'rice', grams: new D(160) },
      { foodId: 'peanuts', grams: new D(40) },
    ],
  };

  it('expands recipes by planned grams / final weight and sums per food', () => {
    const totals = shoppingTotals(
      [
        { foodId: 'recipe', grams: new D(100) }, // half of a 200 g recipe
        { foodId: 'recipe', grams: new D(200) }, // the whole recipe
        { foodId: 'rice', grams: new D(50) }, // plain food
      ],
      new Map([['recipe', recipe]]),
    );
    expect(totals.get('rice')?.toNumber()).toBe(290); // 80 + 160 + 50
    expect(totals.get('peanuts')?.toNumber()).toBe(60);
    expect(totals.has('recipe')).toBe(false);
  });

  it('uses the cooked weight when the recipe has one', () => {
    const totals = shoppingTotals(
      [{ foodId: 'recipe', grams: new D(100) }],
      new Map([['recipe', { ...recipe, cookedWeightG: new D(300) }]]),
    );
    expect(totals.get('rice')?.toString()).toBe('53.33');
    expect(totals.get('peanuts')?.toString()).toBe('13.33');
  });
});
