/**
 * Usage: node dist/src/scripts/import-usda-fdc.js <dir-with-FDC-csv-files>
 * Download (manual, public domain): https://fdc.nal.usda.gov/download-datasets → Foundation Foods CSV.
 * Upserts by sourceReference "fdc:<id>"; names are English (nameEn) until translated.
 */
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../generated/prisma/client';
import { normalizeSearch } from '../modules/foods/food.mapper';
import { loadFdcFoods } from '../modules/foods/importers/usda-fdc';

async function main(): Promise<void> {
  const dir = process.argv[2];
  const url = process.env.DATABASE_URL;
  if (!dir || !url) throw new Error('Usage: DATABASE_URL=... import-usda-fdc <csv-dir>');
  const foods = await loadFdcFoods(dir);
  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: url }) });
  let created = 0;
  let updated = 0;
  try {
    for (const f of foods) {
      const ref = `fdc:${f.fdcId}`;
      const data = {
        name: f.description,
        nameEn: f.description,
        searchText: normalizeSearch(f.description),
        sourceCode: 'USDA_FDC' as const,
        sourceReference: ref,
        ...f.nutrients,
      };
      const existing = await prisma.food.findFirst({
        where: { sourceCode: 'USDA_FDC', sourceReference: ref },
        select: { id: true },
      });
      if (existing) {
        await prisma.food.update({ where: { id: existing.id }, data });
        updated += 1;
      } else {
        await prisma.food.create({
          data: {
            ...data,
            portions: {
              create: f.portions.map((p, i) => ({
                label: p.label,
                labelEn: p.label,
                grams: p.grams,
                isDefault: i === 0,
                sortOrder: i,
              })),
            },
          },
        });
        created += 1;
      }
    }
  } finally {
    await prisma.$disconnect();
  }
  console.log(
    `USDA FDC import: ${created} created, ${updated} updated, ${foods.length} usable foods.`,
  );
}

main().catch((e: unknown) => {
  console.error(e instanceof Error ? e.message : e);
  process.exit(1);
});
