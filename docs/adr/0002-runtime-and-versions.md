# ADR-0002: Runtime y versiones fijadas
- Estado: aceptado · 2026-12-07
- Node **24 LTS** (24.23.0): NestJS 12 es ESM-only; Jest 30 carga ESM vía `require(esm)` sólo en Node ≥24.9 con `--experimental-vm-modules`. Prisma 7 soporta `^24.11`.
- **TypeScript 6.0.3** (no 7.x): ts-jest exige `<7`, typescript-eslint `<6.1`, Nest CLI usa `~6.0`.
- **Prisma 7.10.1** estable: el dist-tag `latest` apunta a 8.0.0-rc; se descarta la RC. Generador `prisma-client` (CJS), adapter `@prisma/adapter-pg`, `prisma.config.ts` (no carga `.env` sola: `process.loadEnvFile`).
- **Flutter 3.50.2 / Dart 3.14.2** (stable vigente).
- PostgreSQL 16. pnpm 10.28.
