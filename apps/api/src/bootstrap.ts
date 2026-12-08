import type { INestApplication } from '@nestjs/common';
import { DocumentBuilder, SwaggerModule, type OpenAPIObject } from '@nestjs/swagger';
import type { NestExpressApplication } from '@nestjs/platform-express';
import helmet from 'helmet';
import { ProblemFilter } from './common/problem.filter';
import type { Env } from './config/env';

/** Shared HTTP configuration for the server, e2e tests and OpenAPI export. */
export function configureApp(app: NestExpressApplication, env: Env): void {
  app.use(helmet());
  app.useBodyParser('json', { limit: '100kb' });
  if (env.TRUST_PROXY) app.set('trust proxy', 1);
  const origins = env.CORS_ORIGINS.split(',')
    .map((o) => o.trim())
    .filter(Boolean);
  // Native mobile clients do not need CORS; only explicitly listed web origins are allowed.
  app.enableCors({ origin: origins.length ? origins : false });
  app.useGlobalFilters(new ProblemFilter());
  app.enableShutdownHooks();
}

export function buildOpenApi(app: INestApplication): OpenAPIObject {
  const config = new DocumentBuilder()
    .setTitle('Nutri AI API')
    .setDescription('Nutrition & wellness API. Nutrient values: null = unknown, never zero.')
    .setVersion('1.0.0')
    .addBearerAuth()
    .build();
  return SwaggerModule.createDocument(app, config);
}
