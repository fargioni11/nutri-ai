import { createParamDecorator, ExecutionContext, SetMetadata } from '@nestjs/common';
import type { Request } from 'express';

export const IS_PUBLIC = 'isPublic';
export const ALLOW_UNPROVISIONED = 'allowUnprovisioned';

/** Route needs no authentication. */
export const Public = () => SetMetadata(IS_PUBLIC, true);
/** Route accepts a valid external (Supabase) identity that has no local account yet. */
export const AllowUnprovisioned = () => SetMetadata(ALLOW_UNPROVISIONED, true);

export interface AuthContext {
  /** Local user id; null only on AllowUnprovisioned routes. */
  userId: string | null;
  externalId: string | null;
  email: string | null;
  emailVerified: boolean;
}

export type AuthedRequest = Request & { auth?: AuthContext };

export const CurrentAuth = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): AuthContext => {
    const req = ctx.switchToHttp().getRequest<AuthedRequest>();
    if (!req.auth) throw new Error('CurrentAuth used on a route without authentication');
    return req.auth;
  },
);

/** Shortcut: authenticated local user id. */
export const UserId = createParamDecorator((_: unknown, ctx: ExecutionContext): string => {
  const req = ctx.switchToHttp().getRequest<AuthedRequest>();
  if (!req.auth?.userId) throw new Error('UserId used on a route without a provisioned user');
  return req.auth.userId;
});
