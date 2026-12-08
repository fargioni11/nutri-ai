# Nutri AI (nombre provisional)

App de nutrición y bienestar para adultos (iOS/Android) — Flutter + NestJS + PostgreSQL. Datos nutricionales trazables, cálculo determinista en backend, IA no autoritativa con confirmación humana. **No está lista para producción** (ver `docs/ROADMAP.md`, fase 8).

Estado actual y resultados reales de pruebas: **`docs/STATUS.md`**.

**Probar en tu PC, Android o iPhone: [`docs/TESTING.md`](docs/TESTING.md).**

## Requisitos
Node 24 LTS (`.nvmrc`), pnpm 10.28, PostgreSQL 16 (local o `docker compose`), Flutter 3.50.2 stable. Android SDK/Xcode sólo para compilar binarios.

## Arranque desde cero
```bash
pnpm install
cp apps/api/.env.example apps/api/.env      # editá JWT_ACCESS_SECRET
docker compose up -d db                      # o un PostgreSQL 16 local con las DB nutri y nutri_test
pnpm --filter api db:migrate
pnpm --filter api build
pnpm --filter api db:seed                    # 37 alimentos SINTÉTICOS marcados + demo@nutri.local
pnpm --filter api dev                        # http://localhost:3000/v1/health · Swagger: /docs
```
App móvil: ver `apps/mobile/README.md` (`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000` en emulador Android).

## Calidad
```bash
scripts/quality.sh all      # format, lint, typecheck, unit, e2e, build, drift del contrato OpenAPI, analyze/test Flutter
```

## Modo demo
Por defecto `AUTH_PROVIDER=local` y `AI_PROVIDER=mock`: sin cuentas externas. Todo lo simulado se declara: `/v1/health` expone `aiSimulated`, los análisis devuelven `isSimulated: true` y los alimentos de seed `source.isSynthetic: true`.

## Documentación
`docs/PRODUCT.md` · `docs/ARCHITECTURE.md` · `docs/API.md` · `docs/AI.md` · `docs/SECURITY.md` · `docs/NUTRITION.md` · `docs/OPERATIONS.md` · `docs/COSTS.md` · `docs/DEPENDENCIES.md` · `docs/adr/` · `docs/legal/` (borradores) · kit original: `docs-kit-README.md`, `PROMPT-MAESTRO.md`.
