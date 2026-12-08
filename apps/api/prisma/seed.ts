/**
 * SYNTHETIC DEMO SEED — values are rounded placeholders for development and UI testing.
 * They are NOT a nutritional reference and must never be presented as real data
 * (source code SYNTHETIC_DEMO, flagged in API and UI). Real data comes from importers
 * (USDA FDC / Open Food Facts) — see docs/NUTRITION.md.
 * Barcodes use the GS1 restricted-circulation prefix 2xx (never assigned to real products).
 */
import { PrismaPg } from '@prisma/adapter-pg';
import * as argon2 from 'argon2';
import { PrismaClient, type FoodState } from '../src/generated/prisma/client';
import { normalizeSearch } from '../src/modules/foods/food.mapper';

type N = number | null;
interface SeedFood {
  name: string;
  nameEn: string;
  state: FoodState;
  brand?: string;
  barcode?: string;
  // energyKcal, proteinG, carbsG, fatG, fiberG, sugarG, saturatedFatG, sodiumMg  (per 100 g)
  n: [number, N, N, N, N, N, N, N];
  portions: [string, string, number][];
}

const FOODS: SeedFood[] = [
  {
    name: 'Arroz blanco crudo',
    nameEn: 'White rice, raw',
    state: 'raw',
    n: [360, 7, 79, 0.6, 1.3, 0.1, 0.2, 5],
    portions: [['Taza', 'Cup', 185]],
  },
  {
    name: 'Arroz blanco cocido',
    nameEn: 'White rice, cooked',
    state: 'cooked',
    n: [130, 2.7, 28, 0.3, 0.4, 0.1, 0.1, 1],
    portions: [
      ['Taza', 'Cup', 160],
      ['Porción chica', 'Small serving', 100],
    ],
  },
  {
    name: 'Fideos secos crudos',
    nameEn: 'Dry pasta, raw',
    state: 'raw',
    n: [370, 13, 75, 1.5, 3, 2.7, 0.3, 6],
    portions: [['Porción', 'Serving', 80]],
  },
  {
    name: 'Fideos cocidos',
    nameEn: 'Pasta, cooked',
    state: 'cooked',
    n: [158, 5.8, 31, 0.9, 1.8, 0.6, 0.2, 1],
    portions: [['Plato', 'Plate', 220]],
  },
  {
    name: 'Pechuga de pollo cruda',
    nameEn: 'Chicken breast, raw',
    state: 'raw',
    n: [120, 22.5, 0, 2.6, 0, 0, 0.6, 45],
    portions: [['Pechuga mediana', 'Medium breast', 200]],
  },
  {
    name: 'Pechuga de pollo a la plancha',
    nameEn: 'Chicken breast, grilled',
    state: 'cooked',
    n: [165, 31, 0, 3.6, 0, 0, 1, 74],
    portions: [['Porción', 'Serving', 120]],
  },
  {
    name: 'Carne vacuna magra cocida',
    nameEn: 'Lean beef, cooked',
    state: 'cooked',
    n: [217, 26, 0, 12, 0, 0, 4.8, 60],
    portions: [['Bife chico', 'Small steak', 150]],
  },
  {
    name: 'Huevo entero',
    nameEn: 'Whole egg',
    state: 'raw',
    n: [143, 12.6, 0.7, 9.5, 0, 0.4, 3.1, 142],
    portions: [['Unidad mediana', 'Medium egg', 50]],
  },
  {
    name: 'Huevo duro',
    nameEn: 'Hard-boiled egg',
    state: 'cooked',
    n: [155, 12.6, 1.1, 10.6, 0, 1.1, 3.3, 124],
    portions: [['Unidad', 'Egg', 50]],
  },
  {
    name: 'Leche descremada',
    nameEn: 'Skim milk',
    state: 'packaged',
    n: [35, 3.4, 5, 0.1, 0, 5, 0.1, 44],
    portions: [
      ['Vaso', 'Glass', 200],
      ['Taza', 'Cup', 240],
    ],
  },
  {
    name: 'Yogur natural entero',
    nameEn: 'Plain whole yogurt',
    state: 'packaged',
    n: [61, 3.5, 4.7, 3.3, 0, 4.7, 2.1, 46],
    portions: [['Pote', 'Cup', 190]],
  },
  {
    name: 'Queso cremoso',
    nameEn: 'Soft cheese',
    state: 'packaged',
    n: [300, 20, 2, 24, 0, null, 15, null],
    portions: [['Porción', 'Serving', 30]],
  },
  {
    name: 'Pan francés',
    nameEn: 'White bread roll',
    state: 'prepared',
    n: [270, 9, 55, 1.5, 2.5, 3, 0.3, 500],
    portions: [['Unidad', 'Roll', 60]],
  },
  {
    name: 'Pan integral',
    nameEn: 'Whole-wheat bread',
    state: 'prepared',
    n: [250, 12, 43, 3.5, 7, 5, 0.7, 450],
    portions: [['Rebanada', 'Slice', 30]],
  },
  {
    name: 'Avena arrollada',
    nameEn: 'Rolled oats',
    state: 'raw',
    n: [380, 13, 66, 7, 10, 1, 1.2, 4],
    portions: [
      ['Cucharada', 'Tablespoon', 10],
      ['Taza', 'Cup', 80],
    ],
  },
  {
    name: 'Banana',
    nameEn: 'Banana',
    state: 'raw',
    n: [89, 1.1, 23, 0.3, 2.6, 12, 0.1, 1],
    portions: [['Unidad mediana', 'Medium banana', 118]],
  },
  {
    name: 'Manzana',
    nameEn: 'Apple',
    state: 'raw',
    n: [52, 0.3, 14, 0.2, 2.4, 10, 0, 1],
    portions: [['Unidad mediana', 'Medium apple', 180]],
  },
  {
    name: 'Naranja',
    nameEn: 'Orange',
    state: 'raw',
    n: [47, 0.9, 12, 0.1, 2.4, 9, 0, 0],
    portions: [['Unidad', 'Orange', 150]],
  },
  {
    name: 'Papa hervida',
    nameEn: 'Potato, boiled',
    state: 'cooked',
    n: [87, 1.9, 20, 0.1, 1.8, 0.9, 0, 4],
    portions: [['Unidad mediana', 'Medium potato', 170]],
  },
  {
    name: 'Batata al horno',
    nameEn: 'Sweet potato, baked',
    state: 'cooked',
    n: [90, 2, 21, 0.2, 3.3, 6.5, 0, 36],
    portions: [['Unidad', 'Sweet potato', 150]],
  },
  {
    name: 'Lentejas cocidas',
    nameEn: 'Lentils, cooked',
    state: 'cooked',
    n: [116, 9, 20, 0.4, 7.9, 1.8, 0.1, 2],
    portions: [['Taza', 'Cup', 200]],
  },
  {
    name: 'Garbanzos cocidos',
    nameEn: 'Chickpeas, cooked',
    state: 'cooked',
    n: [164, 8.9, 27, 2.6, 7.6, 4.8, 0.3, 7],
    portions: [['Taza', 'Cup', 160]],
  },
  {
    name: 'Tomate',
    nameEn: 'Tomato',
    state: 'raw',
    n: [18, 0.9, 3.9, 0.2, 1.2, 2.6, 0, 5],
    portions: [['Unidad', 'Tomato', 120]],
  },
  {
    name: 'Lechuga',
    nameEn: 'Lettuce',
    state: 'raw',
    n: [15, 1.4, 2.9, 0.2, 1.3, 0.8, 0, 28],
    portions: [['Plato', 'Plate', 50]],
  },
  {
    name: 'Zanahoria',
    nameEn: 'Carrot',
    state: 'raw',
    n: [41, 0.9, 10, 0.2, 2.8, 4.7, 0, 69],
    portions: [['Unidad', 'Carrot', 70]],
  },
  {
    name: 'Aceite de girasol',
    nameEn: 'Sunflower oil',
    state: 'packaged',
    n: [884, 0, 0, 100, 0, 0, 10, 0],
    portions: [
      ['Cucharada', 'Tablespoon', 13.6],
      ['Cucharadita', 'Teaspoon', 4.5],
    ],
  },
  {
    name: 'Aceite de oliva',
    nameEn: 'Olive oil',
    state: 'packaged',
    n: [884, 0, 0, 100, 0, 0, 14, 2],
    portions: [['Cucharada', 'Tablespoon', 13.5]],
  },
  {
    name: 'Palta',
    nameEn: 'Avocado',
    state: 'raw',
    n: [160, 2, 8.5, 14.7, 6.7, 0.7, 2.1, 7],
    portions: [['Media unidad', 'Half avocado', 70]],
  },
  {
    name: 'Maní tostado',
    nameEn: 'Roasted peanuts',
    state: 'prepared',
    n: [585, 24, 21, 50, null, 4, 7, null],
    portions: [['Puñado', 'Handful', 30]],
  },
  {
    name: 'Dulce de leche',
    nameEn: 'Dulce de leche',
    state: 'packaged',
    n: [315, 6.8, 55, 7.5, 0, 50, 4.5, 130],
    portions: [['Cucharada', 'Tablespoon', 20]],
  },
  {
    name: 'Empanada de carne al horno',
    nameEn: 'Baked beef empanada',
    state: 'prepared',
    n: [260, 10, 27, 12, null, null, null, null],
    portions: [['Unidad', 'Empanada', 90]],
  },
  {
    name: 'Milanesa de carne frita',
    nameEn: 'Fried breaded beef cutlet',
    state: 'prepared',
    n: [280, 18, 15, 16, 0.8, null, 4, 400],
    portions: [['Unidad mediana', 'Medium cutlet', 150]],
  },
  {
    name: 'Galletitas de agua',
    nameEn: 'Water crackers',
    state: 'packaged',
    brand: 'Marca Demo',
    barcode: '2000000000015',
    n: [420, 10, 70, 11, 3, 2, 4, 700],
    portions: [
      ['Paquete individual', 'Snack pack', 25],
      ['Unidad', 'Cracker', 6],
    ],
  },
  {
    name: 'Barra de cereal',
    nameEn: 'Cereal bar',
    state: 'packaged',
    brand: 'Marca Demo',
    barcode: '2000000000022',
    n: [390, 6, 70, 9, 4, null, 2.5, 150],
    portions: [['Barra', 'Bar', 23]],
  },
  {
    name: 'Gaseosa cola',
    nameEn: 'Cola soda',
    state: 'packaged',
    brand: 'Marca Demo',
    barcode: '2000000000039',
    n: [42, 0, 10.6, 0, 0, 10.6, 0, 4],
    portions: [
      ['Lata', 'Can', 354],
      ['Vaso', 'Glass', 250],
    ],
  },
  {
    name: 'Café negro',
    nameEn: 'Black coffee',
    state: 'prepared',
    n: [2, 0.1, 0, 0, 0, 0, 0, 2],
    portions: [['Taza', 'Cup', 200]],
  },
  {
    name: 'Mate cebado (infusión)',
    nameEn: 'Mate (infusion)',
    state: 'prepared',
    n: [2, null, 0.3, null, null, null, null, null],
    portions: [['Mate', 'Gourd serving', 50]],
  },
];

const KEYS = [
  'energyKcal',
  'proteinG',
  'carbsG',
  'fatG',
  'fiberG',
  'sugarG',
  'saturatedFatG',
  'sodiumMg',
] as const;
const seedId = (i: number) => `00000000-0000-4000-8000-${String(i + 1).padStart(12, '0')}`;

async function main(): Promise<void> {
  const url = process.env.DATABASE_URL;
  if (!url) throw new Error('DATABASE_URL is required');
  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: url }) });
  try {
    for (const [i, f] of FOODS.entries()) {
      const id = seedId(i);
      const nutrients = Object.fromEntries(KEYS.map((k, j) => [k, f.n[j]]));
      const data = {
        name: f.name,
        nameEn: f.nameEn,
        searchText: normalizeSearch(`${f.name} ${f.nameEn} ${f.brand ?? ''}`),
        brand: f.brand ?? null,
        barcode: f.barcode ?? null,
        state: f.state,
        sourceCode: 'SYNTHETIC_DEMO' as const,
        sourceReference: 'synthetic-fixture-v1',
        ...nutrients,
      };
      await prisma.food.upsert({ where: { id }, update: data, create: { id, ...data } });
      await prisma.foodPortion.deleteMany({ where: { foodId: id, entries: { none: {} } } });
      const existing = await prisma.foodPortion.count({ where: { foodId: id } });
      if (existing === 0) {
        await prisma.foodPortion.createMany({
          data: f.portions.map(([label, labelEn, grams], k) => ({
            foodId: id,
            label,
            labelEn,
            grams,
            isDefault: k === 0,
            sortOrder: k,
          })),
        });
      }
    }
    console.log(`Seeded ${FOODS.length} SYNTHETIC_DEMO foods.`);

    if (process.env.SEED_DEMO_USER === 'true') {
      if (process.env.NODE_ENV === 'production')
        throw new Error('Refusing to seed demo user in production');
      const email = 'demo@nutri.local';
      await prisma.user.upsert({
        where: { email },
        update: {},
        create: {
          email,
          passwordHash: await argon2.hash('demo-password-123', { type: argon2.argon2id }),
          displayName: 'Demo',
          acceptedTermsVersion: '2026-12-draft',
          adultConfirmedAt: new Date(),
        },
      });
      console.log(`Demo user ready: ${email} (local development only).`);
    }
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((e: unknown) => {
  console.error(e instanceof Error ? e.message : e);
  process.exit(1);
});
