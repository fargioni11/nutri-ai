# Reglas de calidad
- Puerta de calidad: `scripts/quality.sh [api|mobile|all]`. Debe pasar antes de declarar una tarea terminada.
- Node 24 LTS (`/opt/sdk/node-v24.23.0-linux-x64/bin` en el contenedor cloud), Flutter en `/opt/sdk/flutter/bin`.
- Tests de API: `pnpm --filter api test` (unit) y `pnpm --filter api test:e2e` (requiere PostgreSQL; ver apps/api/.env.example).
- No silenciar salidas de build (`>/dev/null`) al validar: `noEmitOnError` está activo, pero revisá los errores.
- Cambios de contrato: regenerar `packages/contracts/openapi.json` y actualizar `docs/API.md`.
