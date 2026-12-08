# Contrato API v1 (resumen normativo)

El contrato ejecutable es `packages/contracts/openapi.json`, generado desde el backend (`pnpm --filter api openapi:export`). Este documento es el resumen humano; si difieren, manda el OpenAPI generado y se corrige este archivo.

- Base: `/v1`. JSON UTF-8. Fechas de calendario `YYYY-MM-DD` (día local del usuario); instantes ISO-8601 UTC.
- Auth: `Authorization: Bearer <accessToken>` en todo salvo `/v1/health` y `/v1/auth/*`.
- Errores (RFC 9457 simplificado): `{ "type": "about:blank", "title": "...", "status": 400, "code": "VALIDATION_FAILED", "detail": "...", "errors": [{ "field": "grams", "message": "..." }] }`.
- Nutrientes: siempre `number | null`. **`null` = desconocido, nunca cero.** Todos los cálculos ocurren en backend con aritmética decimal; el cliente sólo muestra.
- Identificadores: UUID v4. Escrituras que el cliente puede reintentar offline llevan `clientId` (UUID generado en el dispositivo) e son idempotentes.

## Nutrients
```json
{ "energyKcal": 0, "proteinG": 0, "carbsG": 0, "fatG": 0, "fiberG": null, "sugarG": null, "saturatedFatG": null, "sodiumMg": null }
```

## Auth
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| POST | `/v1/auth/register` | `{ email, password (>=10), displayName?, locale: "es-AR"\|"en", confirmedAdult: true, acceptedTermsVersion }` | 201 `AuthSession` |
| POST | `/v1/auth/login` | `{ email, password }` | 200 `AuthSession` |
| POST | `/v1/auth/refresh` | `{ refreshToken }` | 200 `AuthSession` (rota el refresh token; reuse ⇒ 401 y revoca la familia) |
| POST | `/v1/auth/logout` | `{ refreshToken }` | 204 |
| POST | `/v1/auth/provision` | (sólo `AUTH_PROVIDER=supabase`, con JWT de Supabase) `{ displayName?, locale, confirmedAdult: true, acceptedTermsVersion }` | 201 `User` |

Con `AUTH_PROVIDER=supabase`, register/login/refresh responden 409 `AUTH_PROVIDER_MISMATCH` y cualquier otra ruta responde 403 `ACCOUNT_NOT_PROVISIONED` hasta provisionar.

`AuthSession = { accessToken, refreshToken, expiresIn (s), user: User }`
`User = { id, email, displayName|null, locale, onboardingCompleted: bool }`

## Me / onboarding
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| GET | `/v1/me` | — | `{ user: User, profile: Profile\|null, targets: Targets\|null }` |
| PUT | `/v1/me/profile` | `ProfileInput` | 200 `{ profile, targets, warnings: string[] }` |
| GET | `/v1/me/export` | — | 200 JSON descargable `DataExport` (ADR-0014); `Content-Disposition: attachment`, `Cache-Control: no-store`; límite 3/min |
| DELETE | `/v1/me` | — | 204 (borra cuenta y datos, incluida la suscripción espejada; no cancela la suscripción en la tienda) |

`ProfileInput = { birthDate, sex: "female"|"male", heightCm (120–230), weightKg (35–300), activityLevel: "sedentary"|"light"|"moderate"|"active"|"very_active", goal: "lose"|"maintain"|"gain", weeklyRateKg: 0|0.25|0.5, timezone (IANA) }`
`Targets = { energyKcal, proteinG, carbsG, fatG, fiberG, waterMl, method: "mifflin_st_jeor_v1", minimumApplied: bool }`
Warnings posibles: `LOW_BMI_GOAL_CHANGED_TO_MAINTAIN`, `RATE_CLAMPED`, `ENERGY_FLOOR_APPLIED`, `CONSULT_PROFESSIONAL`.
Edad < 18 ⇒ 422 `UNDERAGE`.

`DataExport` (`formatVersion: 1`): `{ formatVersion, generatedAt, account, profile|null, targets|null, diary[], hydration[], weights[{date, weightKg, source}], ownFoods[], recipes[], shoppingList[], mealPlan[], habits{settings[], checkins[]}, coach{memoryEnabled, consentVersion, consentedAt, memory[]}, aiUsage[] }`. Nutrientes desconocidos = `null`. Sin hash de contraseña, tokens ni columnas internas.

Rate limiting: 429 `RATE_LIMITED` (general `RATE_LIMIT_PER_MIN`, credenciales `AUTH_RATE_LIMIT_PER_MIN`). Fechas futuras (> hoy+1 en la zona del perfil) ⇒ 422 `DATE_IN_FUTURE`.

## Foods
| Método | Ruta | Respuesta |
|---|---|---|
| GET | `/v1/foods?q=&limit=20&cursor=` | `{ items: FoodSummary[], nextCursor: string\|null }` |
| GET | `/v1/foods/{id}` | `FoodDetail` |
| GET | `/v1/foods/barcode/{code}` (8–14 dígitos) | `FoodDetail` o 404 `FOOD_NOT_FOUND`. Equivalencia GTIN: un UPC-A de 12 dígitos encuentra el EAN-13 con 0 inicial (y viceversa / GTIN-14) |
| POST | `/v1/foods` | body `{ name, brand?, barcode?, nutrientsPer100g: Nutrients (energyKcal requerido), portions?: [{label, grams}] }` ⇒ 201 `FoodDetail` (alimento propio, `source.code = "USER"`) |

`FoodSource = { code: "SYNTHETIC_DEMO"|"USDA_FDC"|"OFF"|"USER"|"RECIPE", label, reference|null, isSynthetic: bool }`
`Portion = { id, label, grams }`
`FoodSummary = { id, name, brand|null, state|null, source: FoodSource, energyKcalPer100g|null, defaultPortion: Portion|null }`
`FoodDetail = FoodSummary + { barcode|null, nutrientsPer100g: Nutrients, portions: Portion[] }`
`state = "raw"|"cooked"|"prepared"|"packaged"`

## Diary
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| POST | `/v1/diary/entries` | `{ clientId, date, mealType, foodId, origin?, portionId + quantity \| grams }` | 201 `DiaryEntry` (200 si `clientId` ya existía) |
| PATCH | `/v1/diary/entries/{id}` | `{ mealType?, portionId + quantity \| grams }` | 200 `DiaryEntry` recalculada |
| DELETE | `/v1/diary/entries/{id}` | — | 204 |
| GET | `/v1/diary/days/{date}` | — | `DaySummary` |

`mealType = "breakfast"|"lunch"|"dinner"|"snack"`; `origin = "search"|"barcode"|"manual"|"ai_photo"|"ai_text"|"recipe"|"plan"` (default `search`).
`DiaryEntry = { id, clientId, date, mealType, origin, food: { id, name, brand|null, source: FoodSource }, grams, portion: Portion|null, quantity|null, nutrients: Nutrients, createdAt }`
`DaySummary = { date, targets: Targets|null, totals: Nutrients, unknown: { <nutriente>: nEntradasSinDato }, meals: [{ mealType, totals: Nutrients, entries: DiaryEntry[] }], water: { totalMl, targetMl|null, entries: [{ id, clientId, amountMl, createdAt }] } }`
En `totals`, un nutriente es `null` sólo si **ninguna** entrada lo conoce; si algunas lo desconocen, se suma lo conocido y `unknown[n] > 0` indica subestimación (la UI debe mostrarlo).

## Recetas (fase 5, ADR-0008)
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| GET | `/v1/recipes` | — | `{ items: [{ id, foodId, name, servings, portionGrams, energyKcalPerPortion\|null, ingredientCount, updatedAt }] }` |
| GET | `/v1/recipes/{id}` | — | `RecipeDetail` (404 `RECIPE_NOT_FOUND` si no es tuya) |
| POST | `/v1/recipes` | `RecipeInput` | 201 `RecipeDetail` |
| PUT | `/v1/recipes/{id}` | `RecipeInput` (reemplazo total) | 200 `RecipeDetail` |
| DELETE | `/v1/recipes/{id}` | — | 204 (archiva el alimento derivado: sale de búsquedas, el historial del diario se conserva) |

`RecipeInput = { name (2–120), servings (1–50), cookedWeightG: number|null (peso final pesado; null ⇒ suma cruda), ingredients: [{ foodId, grams (0,01–5000) }] (1–50) }`
`RecipeDetail = { id, foodId, name, servings, cookedWeightG|null, rawWeightG, finalWeightG, portion: Portion, ingredients: [{ id, food: { id, name, brand|null, source }, grams, nutrients }], totals: Nutrients, unknown: { <nutriente>: nIngredientesSinDato }, nutrientsPer100g, nutrientsPerPortion, createdAt, updatedAt }`
- La receta materializa un alimento privado (`source.code = "RECIPE"`, `state = "prepared"`) con porción "Porción (1/N)". Se registra con `POST /v1/diary/entries` usando `foodId` (porción o gramos) y `origin: "recipe"`; cada entrada guarda snapshot.
- Por 100 g = total / peso final × 100. Si **algún** ingrediente no informa un nutriente, ese nutriente es `null` por 100 g y por porción; `totals` muestra la suma conocida y `unknown[n] > 0`.
- Errores: 422 `INGREDIENT_NOT_FOUND` (no visible/archivado; `errors[].field = ingredients.N.foodId`), 422 `NESTED_RECIPE`, 422 `YIELD_OUT_OF_RANGE` (cocido fuera de 0,1×–4× del crudo o por debajo de la materia seca), 422 `RECIPE_TOO_LARGE` (> 20 kg).

## Lista de compras (fase 5)
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| GET | `/v1/shopping-list` | — | `{ items: ShoppingItem[] }` (pendientes primero, luego por creación) |
| PUT | `/v1/shopping-list/items/{id}` | `{ label (1–120), foodId: uuid\|null, grams: number\|null (0,01–100000), checked }` | 200 `ShoppingItem` (upsert idempotente; el `id` lo genera el dispositivo) |
| DELETE | `/v1/shopping-list/items/{id}` | — | 204, idempotente (id inexistente o ajeno: no-op) |
| POST | `/v1/shopping-list/from-recipes` | `{ requestId: uuid, recipes: [{ recipeId, servings (0,5–100) }] (1–20) }` | 200 `{ items }` (lista completa) |

`ShoppingItem = { id, label, foodId|null, grams|null, checked, createdAt, updatedAt }`
- Pensado offline-first: el móvil encola PUT/DELETE y los reintenta; repetir una operación da el mismo resultado.
- `from-recipes`: cada ingrediente se escala por `servings / receta.servings` y se suma por alimento (decimal, 2 decimales). Si existe un ítem **pendiente** del mismo alimento se le suman los gramos (si ese ítem no tenía cantidad, sigue sin cantidad: desconocido ≠ 0); si no, se crea uno con el nombre del alimento. Se aplica una sola vez por `requestId`.
- Errores: 404 `ITEM_NOT_FOUND` (PUT sobre id de otro usuario), 422 `FOOD_NOT_FOUND` (`foodId` no visible), 404 `RECIPE_NOT_FOUND` (`errors[].field = recipes.N.recipeId`), 422 `LIST_FULL` (> 300 ítems).
- Borrar la cuenta elimina la lista.

## Plan semanal (fase 5, ADR-0010)
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| GET | `/v1/plan?from=YYYY-MM-DD&days=1..14` (default 7) | — | `{ from, to, targets\|null, days: [{ date, totals, unknown, entries: PlanEntry[] }] }` (un día por fecha, incluso vacío; entradas ordenadas por comida) |
| PUT | `/v1/plan/entries/{id}` | `{ date, mealType, foodId, grams }` o `{ date, mealType, foodId, portionId, quantity }` | 200 `PlanEntry` (upsert idempotente; el `id` lo genera el dispositivo) |
| DELETE | `/v1/plan/entries/{id}` | — | 204, idempotente (lo ya registrado en el diario se conserva) |
| POST | `/v1/plan/entries/{id}/log` | — | 201 `{ entry, diaryEntry }` registrado; 200 si ya estaba registrado |
| POST | `/v1/plan/shopping-list` | `{ requestId: uuid, from, days (1–14) }` | 200 `{ items: ShoppingItem[] }` (lista de compras completa) |

`PlanEntry = { id, date, mealType, food: { id, name, brand|null, source }, grams, portion: Portion|null, quantity|null, nutrients, diaryEntryId|null }`
- Gramos y nutrientes se calculan en el backend **al leer**, con los datos actuales del alimento: si la entrada es por porción y la receta cambia su porción, el plan se actualiza. Desconocido ≠ 0 (`unknown` por día, como el diario).
- Ventana de planificación: desde 31 días atrás hasta 120 adelante (zona horaria del perfil); máximo 40 ítems por día. No se pueden planificar alimentos archivados (recetas borradas).
- `log` crea la entrada del diario con `origin: "plan"` usando el id del plan como `clientId`: registrar dos veces devuelve la misma entrada. Fechas futuras ⇒ 422 `DATE_IN_FUTURE` (regla del diario). `diaryEntryId` indica si fue registrado (y la entrada del diario sigue existiendo).
- `shopping-list` toma los ítems **no registrados** del rango: una receta se expande a sus ingredientes escalados por gramos planificados / peso final de la receta; cualquier otro alimento se compra tal cual. Se fusiona con la lista de compras como `from-recipes` (pendientes del mismo alimento suman), una vez por `requestId`.
- Errores: 404 `PLAN_ENTRY_NOT_FOUND`, 422 `FOOD_NOT_FOUND`, `PORTION_MISMATCH`, `AMOUNT_TOO_LARGE` (> 5 kg), `DATE_OUT_OF_RANGE`, `PLAN_DAY_FULL`, `PLAN_EMPTY`, `LIST_FULL`.

## Hábitos sin culpa (fase 5, ADR-0011)
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| GET | `/v1/habits?from=YYYY-MM-DD` | — | `HabitWeek` (7 días desde `from`; el móvil envía el lunes) |
| PUT | `/v1/habits/{kind}` | `{ active, targetDays (1–7) }` | 200 `{ kind, active, targetDays }` (idempotente) |
| PUT | `/v1/habits/{kind}/checkins/{date}` | — | 204 (sólo hábitos manuales; idempotente) |
| DELETE | `/v1/habits/{kind}/checkins/{date}` | — | 204 (idempotente) |

`kind = "log_day"|"water"|"fiber"` (automáticos, derivados del diario) `|"vegetables"|"movement"` (manuales). Catálogo cerrado: **no hay hábitos de restricción calórica**.
`HabitWeek = { from, to, today, habits: [{ kind, mode: "auto"|"manual", available, active, targetDays, days: [{ date, status }], doneCount, reached }] }` — siempre incluye todo el catálogo (inactivos por defecto, metas por defecto 3–5 días).
- `status`: `done`, `not_done` (día pasado sin el hábito: **neutro, no es un fallo**), `pending` (hoy, todavía posible), `no_data` (sin objetivo o datos incompletos: desconocido ≠ 0), `upcoming` (futuro).
- `log_day`: al menos una entrada en el diario. `water`: total del día ≥ objetivo de agua. `fiber`: suma conocida ≥ objetivo; si no llega y hay entradas sin dato de fibra ⇒ `no_data`. `water`/`fiber` sin objetivo de perfil ⇒ `available: false`.
- Meta semanal flexible: `reached = doneCount ≥ targetDays`. Sin rachas: cada semana empieza de cero.
- Check-ins: reglas de fecha del diario (no futuro, 422 `DATE_IN_FUTURE`) y hasta 31 días atrás (422 `DATE_OUT_OF_RANGE`).
- Errores: 422 `HABIT_NOT_MANUAL`, `HABIT_UNAVAILABLE` (activar agua/fibra sin objetivo); `kind` fuera del catálogo ⇒ 400.

## Hidratación, peso, progreso
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| POST | `/v1/hydration/entries` | `{ clientId, date, amountMl (1–3000) }` | 201 `{ id, clientId, date, amountMl, createdAt }` |
| DELETE | `/v1/hydration/entries/{id}` | — | 204 |
| PUT | `/v1/weights/{date}` | `{ weightKg, source?: "manual"\|"health" }` (default `manual`) | 200 `{ id, date, weightKg, source }` (uno por día) |
| GET | `/v1/weights?from=&to=` | — | `{ items: [{ id, date, weightKg, source }] }` |
| GET | `/v1/progress?days=7\|30\|90` | — | `{ from, to, days: [{ date, energyKcal, proteinG, carbsG, fatG, waterMl }], weights: [...], targets: Targets\|null }` |

## IA (fase 3)
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| POST | `/v1/ai/meal-analysis` | multipart `image` (jpeg/png/webp ≤ 5 MB) **o** JSON `{ text }` (≤ 500 chars), + `locale` | 200 `MealAnalysis` |

`MealAnalysis = { analysisId, provider, isSimulated: bool, candidates: [{ label, preparation|null, confidence: "low"|"medium"|"high", portionGrams: { min, max, suggested }, matches: FoodSummary[] }], warnings: string[] }`
Errores: 415 `UNSUPPORTED_IMAGE` (validado por magic bytes), 429 `AI_DAILY_LIMIT`, 502 `AI_UNAVAILABLE`, 504 `AI_TIMEOUT`, 422 `AI_REFUSED`.
La IA **no registra nada**: el usuario elige alimento, ajusta gramos y confirma con `POST /v1/diary/entries` (`origin: ai_photo|ai_text`).

## Coach IA (fase 6, ADR-0013)
| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| POST | `/v1/coach/messages` | `{ message (1–500), history?: [{ role: "user"\|"coach", text (≤ 1200) }] (≤ 6), locale? }` | 200 `CoachReply` |
| GET | `/v1/coach/settings` | — | `CoachSettings` |
| PUT | `/v1/coach/settings` | `{ memoryEnabled }` | 200 `CoachSettings` (`false` **borra todas las notas** y el consentimiento) |
| POST | `/v1/coach/memory` | `{ text (2–140) }` | 201 `{ id, text, createdAt }` |
| DELETE | `/v1/coach/memory/{id}` | — | 204 (idempotente; id ajeno = no-op) |
| DELETE | `/v1/coach/memory` | — | 204 (borra todas) |

`CoachReply = { kind: "coach"|"safety", category: null|"crisis"|"urgent"|"eating_disorder"|"pregnancy"|"medical", reply, suggestions: string[] (≤ 3), memoryProposal: string|null, provider, isSimulated, remainingToday: int|null }`
`CoachSettings = { memoryEnabled, consentVersion|null, consentedAt|null, memory: [{ id, text, createdAt }], memoryMaxItems, dailyLimit, usedToday, provider, isSimulated }`
- **Sin estado**: el servidor no guarda conversaciones; la app reenvía hasta 6 turnos. Sólo se registran metadatos de uso (`AiAnalysis`, `inputKind: coach`).
- `kind: "safety"`: texto fijo de derivación escrito por el backend (`provider: "rules"`), sin llamar al modelo ni consumir cupo; también cuando el modelo marca riesgo. Mostrar como información, no como error.
- El modelo recibe sólo agregados de 7 días (proteína/fibra/agua como % del objetivo, días y comidas registradas, hábitos), nunca calorías, peso, nombre ni email. Las respuestas con cifras de calorías, lenguaje médico o moralizante se reemplazan por una respuesta segura.
- `memoryProposal` sólo con memoria activa; la app la guarda únicamente si la persona la acepta (`POST /v1/coach/memory`).
- Errores: 429 `COACH_DAILY_LIMIT` (cupo propio, `COACH_DAILY_LIMIT_PER_USER`, independiente de `AI_DAILY_LIMIT`), 502 `AI_UNAVAILABLE`, 504 `AI_TIMEOUT`, 422 `AI_REFUSED`; memoria: 409 `MEMORY_DISABLED`, 422 `MEMORY_SENSITIVE` (datos de salud no se guardan), 422 `MEMORY_FULL` (máx. 20). `POST /v1/coach/messages` usa el rate limit de IA.

## Suscripciones (fase 7, ADR-0015)
| Método | Ruta | Auth | Respuesta |
|---|---|---|---|
| GET | `/v1/billing/subscription` | usuario | `{ plan: "free"\|"premium", premium: { active, expiresAt\|null, willRenew, billingIssue, store, productId }\|null, limits: { aiDaily, coachDaily }, purchasesEnabled, environment: "sandbox"\|"production" }` |
| POST | `/v1/billing/revenuecat/webhook` | `Authorization` = `REVENUECAT_WEBHOOK_AUTH` (no token de usuario) | 200 `{ outcome }` para todo evento bien formado (`applied`, `duplicate`, `stale`, `ignored_*`, `unknown_user`, `test`, `recorded`, `invalid`); 401 secreto inválido; 400 body inválido; 503 `BILLING_NOT_CONFIGURED` |

Body del webhook: formato de RevenueCat `{ api_version, event: { id, type, app_user_id, original_app_user_id, aliases, entitlement_ids, environment, product_id, store, period_type, expiration_at_ms, event_timestamp_ms, transferred_from, transferred_to, … } }`, parseado de forma tolerante. `premium.active` y los límites los calcula el servidor; la app no decide el plan.
