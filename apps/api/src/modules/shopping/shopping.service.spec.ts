import { Prisma } from '../../generated/prisma/client';
import { aggregateIngredients } from './shopping.service';

const D = Prisma.Decimal;

describe('aggregateIngredients', () => {
  it('scales by wanted / made servings and sums per food', () => {
    const totals = aggregateIngredients(
      [
        {
          servings: 2,
          ingredients: [
            { foodId: 'rice', grams: new D(160) },
            { foodId: 'oil', grams: new D(10) },
          ],
        },
        { servings: 4, ingredients: [{ foodId: 'rice', grams: new D(200) }] },
      ],
      [3, 1],
    );
    expect(totals.get('rice')?.toNumber()).toBe(290); // 240 + 50
    expect(totals.get('oil')?.toNumber()).toBe(15);
  });

  it('rounds to 2 decimals half-up without float drift', () => {
    const totals = aggregateIngredients(
      [{ servings: 3, ingredients: [{ foodId: 'a', grams: new D(100) }] }],
      [1],
    );
    expect(totals.get('a')?.toString()).toBe('33.33');
  });
});
