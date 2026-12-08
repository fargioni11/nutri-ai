import { z } from 'zod';

export const LOCALES = ['es-AR', 'en'] as const;
export const CURRENT_TERMS_VERSION = '2026-12-draft';

const email = z.string().trim().toLowerCase().pipe(z.email().max(254));

export const registerSchema = z.object({
  email,
  password: z.string().min(10, 'Password must have at least 10 characters').max(128),
  displayName: z.string().trim().min(1).max(60).optional(),
  locale: z.enum(LOCALES).default('es-AR'),
  confirmedAdult: z.literal(true, { error: 'Adult confirmation is required' }),
  acceptedTermsVersion: z.literal(CURRENT_TERMS_VERSION, {
    error: 'Current terms must be accepted',
  }),
});

export const loginSchema = z.object({ email, password: z.string().min(1).max(128) });
export const refreshSchema = z.object({ refreshToken: z.string().min(20).max(200) });

export const provisionSchema = registerSchema.omit({ email: true, password: true });

export const userSchema = z.object({
  id: z.uuid(),
  email: z.string(),
  displayName: z.string().nullable(),
  locale: z.string(),
  onboardingCompleted: z.boolean(),
});

export const authSessionSchema = z.object({
  accessToken: z.string(),
  refreshToken: z.string(),
  expiresIn: z.number().int(),
  user: userSchema,
});

export type RegisterInput = z.infer<typeof registerSchema>;
export type LoginInput = z.infer<typeof loginSchema>;
export type ProvisionInput = z.infer<typeof provisionSchema>;
export type UserDto = z.infer<typeof userSchema>;
export type AuthSession = z.infer<typeof authSessionSchema>;
