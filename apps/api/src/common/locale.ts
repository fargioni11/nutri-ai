import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

/** Resolves the display locale of a user (used for localized food/portion names). */
@Injectable()
export class LocaleService {
  constructor(private readonly prisma: PrismaService) {}

  async forUser(userId: string): Promise<string> {
    const u = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { locale: true },
    });
    return u?.locale ?? 'es-AR';
  }
}
