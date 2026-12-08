import { createHash, randomBytes } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { createRemoteJWKSet, jwtVerify, SignJWT, type JWTVerifyGetKey } from 'jose';
import { ENV, type Env } from '../../config/env';
import { AppError } from '../../common/app-error';

const ISSUER = 'nutri-ai-api';
const AUDIENCE = 'nutri-ai-app';

export interface ExternalIdentity {
  externalId: string;
  email: string | null;
  emailVerified: boolean;
}

@Injectable()
export class TokenService {
  private readonly secret: Uint8Array;
  private jwks: JWTVerifyGetKey | null = null;

  constructor(@Inject(ENV) private readonly env: Env) {
    this.secret = new TextEncoder().encode(env.JWT_ACCESS_SECRET);
  }

  get accessTtlSeconds(): number {
    return this.env.JWT_ACCESS_TTL_SECONDS;
  }

  async signAccess(userId: string): Promise<string> {
    return new SignJWT({})
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setSubject(userId)
      .setIssuer(ISSUER)
      .setAudience(AUDIENCE)
      .setIssuedAt()
      .setExpirationTime(`${this.env.JWT_ACCESS_TTL_SECONDS}s`)
      .sign(this.secret);
  }

  async verifyAccess(token: string): Promise<string> {
    try {
      const { payload } = await jwtVerify(token, this.secret, {
        issuer: ISSUER,
        audience: AUDIENCE,
        algorithms: ['HS256'],
      });
      if (!payload.sub) throw new Error('missing sub');
      return payload.sub;
    } catch {
      throw new AppError(401, 'INVALID_TOKEN', 'Invalid or expired access token');
    }
  }

  /**
   * Verifies a Supabase Auth access token against the project's JWKS.
   * NOT verified against a real Supabase project in this repo (no credentials); see docs/STATUS.md.
   */
  async verifySupabase(token: string): Promise<ExternalIdentity> {
    const { SUPABASE_JWKS_URL, SUPABASE_ISSUER, SUPABASE_AUDIENCE } = this.env;
    if (!SUPABASE_JWKS_URL || !SUPABASE_ISSUER) {
      throw new AppError(503, 'AUTH_NOT_CONFIGURED', 'Supabase auth is not configured');
    }
    this.jwks ??= createRemoteJWKSet(new URL(SUPABASE_JWKS_URL));
    try {
      const { payload } = await jwtVerify(token, this.jwks, {
        issuer: SUPABASE_ISSUER,
        audience: SUPABASE_AUDIENCE,
      });
      if (!payload.sub) throw new Error('missing sub');
      const email = typeof payload.email === 'string' ? payload.email.toLowerCase() : null;
      // Supabase exposes verification via email_verified (or user_metadata.email_verified).
      const meta = payload.user_metadata as { email_verified?: unknown } | undefined;
      const emailVerified = payload.email_verified === true || meta?.email_verified === true;
      return { externalId: payload.sub, email, emailVerified };
    } catch {
      throw new AppError(401, 'INVALID_TOKEN', 'Invalid or expired access token');
    }
  }

  newRefreshToken(): { token: string; hash: string } {
    const token = randomBytes(32).toString('base64url');
    return { token, hash: TokenService.hash(token) };
  }

  static hash(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }
}
