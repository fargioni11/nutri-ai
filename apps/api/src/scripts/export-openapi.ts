import 'reflect-metadata';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from '../app.module';
import { buildOpenApi, configureApp } from '../bootstrap';
import { ENV, type Env } from '../config/env';

/** Writes packages/contracts/openapi.json (no DB connection needed: Prisma connects lazily). */
async function run(): Promise<void> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule, {
    logger: false,
    bodyParser: false,
  });
  configureApp(app, app.get<Env>(ENV));
  const doc = buildOpenApi(app);
  const out = resolve(__dirname, '../../../../../packages/contracts/openapi.json');
  writeFileSync(out, `${JSON.stringify(doc, null, 2)}\n`);
  await app.close();
  console.log(`OpenAPI written to ${out}`);
}

void run();
