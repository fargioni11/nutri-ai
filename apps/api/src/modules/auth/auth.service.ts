import { randomUUID } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import * as argon2 from 'argon2';
import { ENV, type Env } from '../../config/env';
import { AppError } from '../../common/app-error';
import { PrismaService } from '../../prisma/prisma.service';
import type { User } from '../../generated/prisma/client';
import type {
  AuthSession,
  LoginInput,
  ProvisionInput,
  RegisterInput,
  UserDto,
} from './auth.schemas';
import { TokenService, type ExternalIdentity } from './token.service';

// OWASP-recommended argon2id baseline (19 MiB, t=2, p=1).
const ARGON_OPTIONS = {
  type: argon2.argon2id as typeof argon2.argon2id,
  memoryCost: 19456,
  timeCost: 2,
  parallelism: 1,
} satisfies argon2.HashOptions & { raw?: false };

@Injectable()
export class AuthService {
  /** Used to equalize timing when the email does not exist (prevents enumeration). */
  private dummyHash: Promise<string> | null = null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokenService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async register(input: RegisterInput): Promise<AuthSession> {
    this.assertLocalProvider();
    const existing = await this.prisma.user.findUnique({ where: { email: input.email } });
    if (existing)
      throw new AppError(409, 'EMAIL_TAKEN', 'An account with this email already exists');
    const passwordHash = await argon2.hash(input.password, ARGON_OPTIONS);
    const user = await this.prisma.user.create({
      data: {
        email: input.email,
        passwordHash,
        displayName: input.displayName ?? null,
        locale: input.locale,
        acceptedTermsVersion: input.acceptedTermsVersion,
        adultConfirmedAt: new Date(),
      },
    });
    return this.issueSession(user, randomUUID());
  }

  async login(input: LoginInput): Promise<AuthSession> {
    this.assertLocalProvider();
    const user = await this.prisma.user.findUnique({ where: { email: input.email } });
    if (!user?.passwordHash) {
      await argon2.verify(await this.getDummyHash(), input.password).catch(() => false);
      throw new AppError(401, 'INVALID_CREDENTIALS', 'Invalid email or password');
    }
    const ok = await argon2.verify(user.passwordHash, input.password);
    if (!ok) throw new AppError(401, 'INVALID_CREDENTIALS', 'Invalid email or password');
    return this.issueSession(user, randomUUID());
  }

  /** Rotates the refresh token. Reusing a rotated token revokes the whole family. */
  async refresh(refreshToken: string): Promise<AuthSession> {
    this.assertLocalProvider();
    const hash = TokenService.hash(refreshToken);
    const stored = await this.prisma.refreshToken.findUnique({
      where: { tokenHash: hash },
      include: { user: true },
    });
    if (!stored) throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'Invalid refresh token');

    if (stored.revokedAt || stored.replacedAt) {
      await this.revokeFamily(stored.familyId);
      throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'Refresh token reuse detected');
    }
    if (stored.expiresAt <= new Date()) {
      throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'Refresh token expired');
    }
    // Atomic claim: only one concurrent refresh can rotate a given token.
    const claimed = await this.prisma.refreshToken.updateMany({
      where: { id: stored.id, replacedAt: null, revokedAt: null },
      data: { replacedAt: new Date() },
    });
    if (claimed.count !== 1) {
      // Lost a concurrent race for the same token: treat as reuse and revoke the family.
      await this.revokeFamily(stored.familyId);
      throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'Refresh token reuse detected');
    }
    return this.issueSession(stored.user, stored.familyId);
  }

  async logout(refreshToken: string): Promise<void> {
    const hash = TokenService.hash(refreshToken);
    const stored = await this.prisma.refreshToken.findUnique({ where: { tokenHash: hash } });
    if (!stored) return;
    await this.revokeFamily(stored.familyId);
  }

  /** Creates the local account for a verified external (Supabase) identity. */
  async provision(identity: ExternalIdentity, input: ProvisionInput): Promise<UserDto> {
    if (this.env.AUTH_PROVIDER !== 'supabase') {
      throw new AppError(
        409,
        'AUTH_PROVIDER_MISMATCH',
        'Provisioning is only used with external auth',
      );
    }
    if (!identity.email) throw new AppError(422, 'EMAIL_REQUIRED', 'Identity has no email');
    if (!identity.emailVerified) {
      throw new AppError(403, 'EMAIL_NOT_VERIFIED', 'Verify your email before continuing');
    }
    const user = await this.prisma.user.upsert({
      where: { externalId: identity.externalId },
      update: {},
      create: {
        email: identity.email,
        authProvider: 'SUPABASE',
        externalId: identity.externalId,
        displayName: input.displayName ?? null,
        locale: input.locale,
        acceptedTermsVersion: input.acceptedTermsVersion,
        adultConfirmedAt: new Date(),
      },
    });
    return this.toUserDto(user, false);
  }

  async toUserDtoById(userId: string): Promise<UserDto> {
    const user = await this.prisma.user.findUniqueOrThrow({ where: { id: userId } });
    const hasProfile = (await this.prisma.profile.count({ where: { userId } })) > 0;
    return this.toUserDto(user, hasProfile);
  }

  toUserDto(user: User, onboardingCompleted: boolean): UserDto {
    return {
      id: user.id,
      email: user.email,
      displayName: user.displayName,
      locale: user.locale,
      onboardingCompleted,
    };
  }

  private async issueSession(user: User, familyId: string): Promise<AuthSession> {
    const { token, hash } = this.tokens.newRefreshToken();
    const expiresAt = new Date(Date.now() + this.env.REFRESH_TOKEN_TTL_DAYS * 86_400_000);
    await this.prisma.refreshToken.create({
      data: { userId: user.id, familyId, tokenHash: hash, expiresAt },
    });
    const onboardingCompleted =
      (await this.prisma.profile.count({ where: { userId: user.id } })) > 0;
    return {
      accessToken: await this.tokens.signAccess(user.id),
      refreshToken: token,
      expiresIn: this.tokens.accessTtlSeconds,
      user: this.toUserDto(user, onboardingCompleted),
    };
  }

  private async revokeFamily(familyId: string): Promise<void> {
    await this.prisma.refreshToken.updateMany({
      where: { familyId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  private assertLocalProvider(): void {
    if (this.env.AUTH_PROVIDER !== 'local') {
      throw new AppError(
        409,
        'AUTH_PROVIDER_MISMATCH',
        'Use the configured identity provider to sign in',
      );
    }
  }

  private getDummyHash(): Promise<string> {
    this.dummyHash ??= argon2.hash('timing-equalizer-not-a-password', ARGON_OPTIONS);
    return this.dummyHash;
  }
}
