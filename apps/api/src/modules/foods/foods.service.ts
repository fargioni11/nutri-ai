import { Inject, Injectable, Logger } from '@nestjs/common';
import { ENV, type Env } from '../../config/env';
import { AppError } from '../../common/app-error';
import { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { barcodeVariants } from './barcode';
import { normalizeSearch, toFoodDetail, toFoodSummary, type FoodWithPortions } from './food.mapper';
import type { CreateFoodInput, FoodDetail, SearchQuery } from './foods.schemas';
import { fetchOffProduct, parseOffProduct } from './open-food-facts';

export const OFF_FETCH = Symbol('OFF_FETCH');

@Injectable()
export class FoodsService {
  private readonly logger = new Logger('Foods');

  constructor(
    private readonly prisma: PrismaService,
    @Inject(ENV) private readonly env: Env,
    @Inject(OFF_FETCH) private readonly offFetch: typeof fetch,
  ) {}

  /** Foods visible to a user: public catalog + their own private foods. */
  private visibleTo(userId: string): Prisma.FoodWhereInput {
    return { OR: [{ ownerId: null }, { ownerId: userId }] };
  }

  /** Visible and not archived (deleted recipes stay resolvable only by id). */
  private searchableBy(userId: string): Prisma.FoodWhereInput {
    return { ...this.visibleTo(userId), archived: false };
  }

  async search(userId: string, query: SearchQuery, locale: string) {
    const offset = query.cursor ? Number(query.cursor) : 0;
    const take = query.limit + 1;
    const q = normalizeSearch(query.q);

    let ids: string[];
    if (q.length === 0) {
      const rows = await this.prisma.food.findMany({
        where: this.searchableBy(userId),
        orderBy: [{ ownerId: { sort: 'desc', nulls: 'last' } }, { name: 'asc' }],
        skip: offset,
        take,
        select: { id: true },
      });
      ids = rows.map((r) => r.id);
    } else {
      const escape = (t: string) => t.replace(/[\\%_]/g, (c) => `\\${c}`);
      // Every token must match (order-free): "arroz coc" finds "arroz blanco cocido".
      const tokens = q.split(' ').slice(0, 6);
      const tokenFilters = Prisma.join(
        tokens.map((t) => Prisma.sql`"searchText" ILIKE ${`%${escape(t)}%`}`),
        ' AND ',
      );
      // Ranked by: own foods first, prefix match, trigram similarity. Fully parameterized.
      const rows = await this.prisma.$queryRaw<{ id: string }[]>`
        SELECT id FROM "Food"
        WHERE ("ownerId" IS NULL OR "ownerId" = ${userId}::uuid)
          AND NOT "archived"
          AND ${tokenFilters}
        ORDER BY ("ownerId" IS NOT NULL) DESC,
                 ("searchText" LIKE ${`${escape(q)}%`}) DESC,
                 similarity("searchText", ${q}) DESC,
                 "name" ASC
        OFFSET ${offset} LIMIT ${take}`;
      ids = rows.map((r) => r.id);
    }

    const hasMore = ids.length > query.limit;
    const pageIds = ids.slice(0, query.limit);
    const foods = await this.prisma.food.findMany({
      where: { id: { in: pageIds } },
      include: { portions: true },
    });
    const byId = new Map(foods.map((f) => [f.id, f]));
    return {
      items: pageIds.flatMap((id) => {
        const f = byId.get(id);
        return f ? [toFoodSummary(f, locale)] : [];
      }),
      nextCursor: hasMore ? String(offset + query.limit) : null,
    };
  }

  async getVisible(userId: string, id: string): Promise<FoodWithPortions> {
    const food = await this.prisma.food.findFirst({
      where: { id, ...this.visibleTo(userId) },
      include: { portions: true },
    });
    if (!food) throw AppError.notFound('FOOD_NOT_FOUND', 'Food not found');
    return food;
  }

  async detail(userId: string, id: string, locale: string): Promise<FoodDetail> {
    return toFoodDetail(await this.getVisible(userId, id), locale);
  }

  async byBarcode(userId: string, barcode: string, locale: string): Promise<FoodDetail> {
    const food = await this.prisma.food.findFirst({
      where: { barcode: { in: barcodeVariants(barcode) }, ...this.searchableBy(userId) },
      include: { portions: true },
      orderBy: { ownerId: { sort: 'desc', nulls: 'last' } },
    });
    if (food) return toFoodDetail(food, locale);
    const imported = this.env.OFF_ENABLED ? await this.importFromOff(barcode, locale) : null;
    if (!imported) throw AppError.notFound('FOOD_NOT_FOUND', 'No food with this barcode');
    return toFoodDetail(imported, locale);
  }

  /** Looks up Open Food Facts and caches the product in the public catalog. */
  private async importFromOff(barcode: string, locale: string): Promise<FoodWithPortions | null> {
    let product;
    try {
      product = parseOffProduct(
        await fetchOffProduct(barcode, {
          baseUrl: this.env.OFF_BASE_URL,
          userAgent: this.env.OFF_USER_AGENT,
          fetchImpl: this.offFetch,
        }),
        locale,
      );
    } catch {
      this.logger.warn('Open Food Facts lookup failed');
      return null;
    }
    if (!product) return null;
    try {
      return await this.prisma.food.create({
        data: {
          name: product.name,
          searchText: normalizeSearch(`${product.name} ${product.brand ?? ''}`),
          brand: product.brand,
          barcode: product.code,
          state: 'packaged',
          sourceCode: 'OFF',
          sourceReference: product.code,
          ...product.nutrients,
          portions: product.servingGrams
            ? {
                create: [
                  {
                    label: 'Porción declarada',
                    labelEn: 'Declared serving',
                    grams: product.servingGrams,
                    isDefault: true,
                  },
                ],
              }
            : undefined,
        },
        include: { portions: true },
      });
    } catch (e) {
      // Concurrent import of the same barcode: return the stored one.
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        return this.prisma.food.findFirst({
          where: { barcode: { in: barcodeVariants(barcode) }, ownerId: null },
          include: { portions: true },
        });
      }
      throw e;
    }
  }

  async createCustom(userId: string, input: CreateFoodInput, locale: string): Promise<FoodDetail> {
    const n = input.nutrientsPer100g;
    const food = await this.prisma.food.create({
      data: {
        name: input.name,
        searchText: normalizeSearch(`${input.name} ${input.brand ?? ''}`),
        brand: input.brand ?? null,
        barcode: input.barcode ?? null,
        state: input.barcode ? 'packaged' : null,
        sourceCode: 'USER',
        ownerId: userId,
        energyKcal: n.energyKcal,
        proteinG: n.proteinG,
        carbsG: n.carbsG,
        fatG: n.fatG,
        fiberG: n.fiberG,
        sugarG: n.sugarG,
        saturatedFatG: n.saturatedFatG,
        sodiumMg: n.sodiumMg,
        portions: {
          create: input.portions.map((p, i) => ({
            label: p.label,
            grams: p.grams,
            isDefault: i === 0,
            sortOrder: i,
          })),
        },
      },
      include: { portions: true },
    });
    return toFoodDetail(food, locale);
  }
}
