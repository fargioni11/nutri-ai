import { existsSync } from 'node:fs';
import { defineConfig } from 'prisma/config';

// Prisma 7 does not auto-load .env. Load it natively when present (local dev only).
if (existsSync('.env')) process.loadEnvFile('.env');

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  // Not needed by `prisma generate`; migrate/deploy fail clearly if missing.
  datasource: { url: process.env.DATABASE_URL ?? '' },
});
