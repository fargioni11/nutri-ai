import { Controller, Get, Inject } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { ENV, type Env } from '../../config/env';
import { AppError } from '../../common/app-error';
import { PrismaService } from '../../prisma/prisma.service';
import { Public } from '../auth/auth.decorators';

@ApiTags('health')
@Public()
@Controller('v1/health')
export class HealthController {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  @Get()
  async check() {
    try {
      await this.prisma.$queryRaw`SELECT 1`;
    } catch {
      throw new AppError(503, 'DB_UNAVAILABLE', 'Database unavailable');
    }
    // Exposes which providers are simulated so clients never present mocks as real.
    return {
      status: 'ok',
      authProvider: this.env.AUTH_PROVIDER,
      aiProvider: this.env.AI_PROVIDER,
      aiSimulated: this.env.AI_PROVIDER === 'mock',
    };
  }
}
