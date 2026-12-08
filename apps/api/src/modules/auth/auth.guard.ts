import { CanActivate, ExecutionContext, Inject, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { ENV, type Env } from '../../config/env';
import { AppError } from '../../common/app-error';
import { PrismaService } from '../../prisma/prisma.service';
import { ALLOW_UNPROVISIONED, IS_PUBLIC, type AuthedRequest } from './auth.decorators';
import { TokenService } from './token.service';

@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly tokens: TokenService,
    private readonly prisma: PrismaService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const targets = [context.getHandler(), context.getClass()];
    if (this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, targets)) return true;

    const req = context.switchToHttp().getRequest<AuthedRequest>();
    const header = req.headers.authorization;
    if (!header?.startsWith('Bearer ')) {
      throw new AppError(401, 'UNAUTHENTICATED', 'Missing bearer token');
    }
    const token = header.slice('Bearer '.length).trim();

    if (this.env.AUTH_PROVIDER === 'local') {
      const userId = await this.tokens.verifyAccess(token);
      const exists = await this.prisma.user.count({ where: { id: userId } });
      if (!exists) throw new AppError(401, 'INVALID_TOKEN', 'User no longer exists');
      req.auth = { userId, externalId: null, email: null, emailVerified: false };
      return true;
    }

    const identity = await this.tokens.verifySupabase(token);
    const user = await this.prisma.user.findUnique({
      where: { externalId: identity.externalId },
      select: { id: true },
    });
    if (!user && !this.reflector.getAllAndOverride<boolean>(ALLOW_UNPROVISIONED, targets)) {
      throw new AppError(403, 'ACCOUNT_NOT_PROVISIONED', 'Complete account setup first');
    }
    req.auth = { userId: user?.id ?? null, ...identity };
    return true;
  }
}
