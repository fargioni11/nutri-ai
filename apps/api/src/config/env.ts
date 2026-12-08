import { z } from 'zod';

const bool = z
  .enum(['true', 'false'])
  .default('false')
  .transform((v) => v === 'true');

export const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().min(1).max(65535).default(3000),
    DATABASE_URL: z.string().url(),
    CORS_ORIGINS: z.string().default(''),
    AUTH_PROVIDER: z.enum(['local', 'supabase']).default('local'),
    JWT_ACCESS_SECRET: z.string().min(32, 'JWT_ACCESS_SECRET must be at least 32 chars'),
    JWT_ACCESS_TTL_SECONDS: z.coerce.number().int().min(60).max(3600).default(900),
    REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().min(1).max(90).default(30),
    SUPABASE_JWKS_URL: z.string().url().optional(),
    SUPABASE_ISSUER: z.string().optional(),
    SUPABASE_AUDIENCE: z.string().default('authenticated'),
    AI_PROVIDER: z.enum(['mock', 'openai', 'gemini']).default('mock'),
    OPENAI_API_KEY: z.string().optional(),
    OPENAI_MODEL: z.string().optional(),
    GEMINI_API_KEY: z.string().optional(),
    GEMINI_MODEL: z.string().optional(),
    AI_MAX_OUTPUT_TOKENS: z.coerce.number().int().min(100).max(4000).default(800),
    AI_TIMEOUT_MS: z.coerce.number().int().min(1000).max(60000).default(20000),
    AI_DAILY_LIMIT_PER_USER: z.coerce.number().int().min(0).max(1000).default(20),
    COACH_DAILY_LIMIT_PER_USER: z.coerce.number().int().min(0).max(1000).default(20),
    AI_DAILY_LIMIT_PER_USER_PREMIUM: z.coerce.number().int().min(0).max(1000).default(60),
    COACH_DAILY_LIMIT_PER_USER_PREMIUM: z.coerce.number().int().min(0).max(1000).default(60),
    /** Value RevenueCat sends in the `Authorization` header; unset = webhook disabled. */
    REVENUECAT_WEBHOOK_AUTH: z
      .string()
      .min(32, 'REVENUECAT_WEBHOOK_AUTH must be at least 32 chars')
      .optional(),
    REVENUECAT_ENTITLEMENT_ID: z.string().min(1).default('premium'),
    BILLING_ENVIRONMENT: z.enum(['sandbox', 'production']).default('sandbox'),
    AI_PROMPTS_DIR: z.string().optional(),
    OFF_ENABLED: bool,
    OFF_BASE_URL: z.string().url().default('https://world.openfoodfacts.org'),
    OFF_USER_AGENT: z.string().default('NutriAI/0.1 (contact: pending)'),
    TRUST_PROXY: bool,
    RATE_LIMIT_PER_MIN: z.coerce.number().int().min(1).max(100000).default(120),
    AI_RATE_LIMIT_PER_MIN: z.coerce.number().int().min(1).max(100000).default(6),
    AUTH_RATE_LIMIT_PER_MIN: z.coerce.number().int().min(1).max(100000).default(10),
  })
  .superRefine((env, ctx) => {
    if (env.AUTH_PROVIDER === 'supabase' && (!env.SUPABASE_JWKS_URL || !env.SUPABASE_ISSUER)) {
      ctx.addIssue({
        code: 'custom',
        message: 'SUPABASE_JWKS_URL and SUPABASE_ISSUER are required when AUTH_PROVIDER=supabase',
      });
    }
    if (env.AI_PROVIDER === 'openai' && (!env.OPENAI_API_KEY || !env.OPENAI_MODEL)) {
      ctx.addIssue({ code: 'custom', message: 'OPENAI_API_KEY and OPENAI_MODEL are required' });
    }
    if (env.AI_PROVIDER === 'gemini' && (!env.GEMINI_API_KEY || !env.GEMINI_MODEL)) {
      ctx.addIssue({ code: 'custom', message: 'GEMINI_API_KEY and GEMINI_MODEL are required' });
    }
  });

export type Env = z.infer<typeof envSchema>;

/** Parses env and fails fast without echoing secret values. */
export function loadEnv(source: NodeJS.ProcessEnv = process.env): Env {
  const parsed = envSchema.safeParse(source);
  if (!parsed.success) {
    const issues = parsed.error.issues
      .map((i) => `${i.path.join('.') || 'env'}: ${i.message}`)
      .join('; ');
    throw new Error(`Invalid configuration: ${issues}`);
  }
  return parsed.data;
}

export const ENV = Symbol('ENV');
