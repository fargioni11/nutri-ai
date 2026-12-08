# Arquitectura

## Monorepo
```
apps/api        NestJS 12 + Prisma 7 + PostgreSQL 16 (monolito modular)
apps/mobile     Flutter 3.50 (Riverpod, GoRouter, Drift, Dio, ARB es/en)
packages/contracts/openapi.json   contrato generado desde el backend (fuente ejecutable)
ai/prompts      prompts versionados, cargados verbatim por el backend
ai/evals        casos de evaluación
docs/           producto, arquitectura, seguridad, IA, nutrición, ADRs, estado
```

## Backend (feature-first por módulo)
`config` (env validado con zod, falla rápido sin imprimir secretos) · `prisma` (cliente con adapter `pg`) · `common` (errores RFC 9457, `ZodPipe`, fechas) · `modules/{auth, me, foods, nutrition, diary, hydration, weights, progress, ai, recipes, shopping, plan, habits, coach, billing, health}`.

- **Validación única**: los esquemas zod validan en runtime y generan el JSON Schema de Swagger → OpenAPI sin duplicar DTOs.
- **Reglas de negocio puras y testeadas**: `nutrition/nutrients.ts` (aritmética decimal, desconocidos) y `me/targets.calculator.ts` (objetivos). Controladores finos.
- **Snapshot nutricional por entrada**: cada `DiaryEntry` guarda gramos y nutrientes calculados al registrar (auditable aunque el alimento se corrija). PATCH recalcula con el valor vigente.
- **Idempotencia offline**: `clientId` UUID del dispositivo, único por usuario, en diario e hidratación (201 creado / 200 existente; carrera concurrente resuelta por P2002). Lista de compras: id del ítem generado por el dispositivo con `PUT` de estado completo y `DELETE` idempotente; copia local + outbox escritos en una transacción y reemplazo desde el servidor sólo sin operaciones pendientes (ADR-0009). Plan semanal: id del dispositivo reutilizado como `clientId` del diario al registrar (ADR-0010). Hábitos: check-ins `PUT`/`DELETE` idempotentes por clave natural (usuario, hábito, fecha) (ADR-0011). Recordatorios: estado sólo en el dispositivo, avisos puntuales re-planificados de forma idempotente (se cancelan los pendientes y se programa el plan completo) (ADR-0012).
- **Fechas**: día calendario `YYYY-MM-DD` del usuario (Postgres `DATE`); "hoy" se calcula con la zona IANA del perfil.
- **Búsqueda**: `searchText` normalizado (minúsculas, sin acentos), tokens AND con `ILIKE` + índice GIN `pg_trgm`, ranking por propios/prefijo/similitud. SQL 100% parametrizado.
- **Auth**: guard global (`@Public` para excepciones). `AUTH_PROVIDER=local` (argon2id + JWT HS256 15 min + refresh opaco rotativo con detección de reuso) o `supabase` (JWKS, `POST /v1/auth/provision` crea la cuenta local con confirmación 18+ y términos).
- **IA**: interfaz `AiProvider` (mock / OpenAI / Gemini) seleccionada por env. Ver `docs/AI.md`.
- **Coach** (ADR-0013): sin estado en el servidor (el cliente envía los últimos turnos y el chat vive sólo en memoria del dispositivo); clasificador y filtros puros en `coach-safety.ts`; contexto agregado por `CoachContextLoader` reutilizando `HabitsService`; reutiliza la interfaz `AiProvider` (`coach()`).
- **Billing** (ADR-0015): el plan vive en el backend, espejado desde webhooks de RevenueCat (`revenuecat.ts` puro + `BillingService`); los cupos de IA/coach consultan `BillingService.limitsFor`. **Exportación** (ADR-0014): `DataExportService` en `me`. **Salud** (ADR-0016): sólo en mobile (`HealthGateway`); el backend recibe pesos con `source: health`.
- **Rate limiting**: bucket general y bucket estricto para credenciales.

## Mobile
Feature-first + capas `data/domain/presentation`; repositorios tras interfaces; sin reglas nutricionales en cliente (sólo presenta lo que calcula el backend). Detalle en `apps/mobile/README.md`.

## Decisiones de infraestructura (diferidas, ver ROADMAP)
S3-compatible para fotos (hoy las imágenes **no se persisten**), Redis/BullMQ sólo al introducir jobs reales, RevenueCat, FCM/APNs, HealthKit/Health Connect.
