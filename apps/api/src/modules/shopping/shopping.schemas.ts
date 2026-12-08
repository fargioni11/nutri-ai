import { z } from 'zod';

export const MAX_SHOPPING_ITEMS = 300;
export const MAX_ITEM_GRAMS = 100000;

/** Full item state; PUT is an idempotent upsert keyed by the device-generated id. */
export const shoppingItemInputSchema = z.object({
  label: z.string().trim().min(1).max(120),
  foodId: z.uuid().nullable().default(null),
  grams: z.number().min(0.01).max(MAX_ITEM_GRAMS).nullable().default(null),
  checked: z.boolean().default(false),
});

export const fromRecipesSchema = z.object({
  /** Device-generated; a retried request is applied once. */
  requestId: z.uuid(),
  recipes: z
    .array(z.object({ recipeId: z.uuid(), servings: z.number().min(0.5).max(100) }))
    .min(1)
    .max(20),
});

export const shoppingItemSchema = z.object({
  id: z.uuid(),
  label: z.string(),
  foodId: z.uuid().nullable(),
  grams: z.number().nullable(),
  checked: z.boolean(),
  createdAt: z.string(),
  updatedAt: z.string(),
});

export const shoppingListSchema = z.object({ items: z.array(shoppingItemSchema) });

export type ShoppingItemInput = z.infer<typeof shoppingItemInputSchema>;
export type FromRecipesInput = z.infer<typeof fromRecipesSchema>;
export type ShoppingItemDto = z.infer<typeof shoppingItemSchema>;
