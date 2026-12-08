import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AppError } from './app-error';
import { addDays, todayIn } from './dates';

/** Rejects log dates in the future (allowing +1 day of timezone slack) or absurdly old. */
@Injectable()
export class DateGuard {
  constructor(private readonly prisma: PrismaService) {}

  async timezoneOf(userId: string): Promise<string> {
    const p = await this.prisma.profile.findUnique({
      where: { userId },
      select: { timezone: true },
    });
    return p?.timezone ?? 'UTC';
  }

  async assertLoggable(userId: string, date: string): Promise<void> {
    const today = todayIn(await this.timezoneOf(userId));
    if (date > addDays(today, 1))
      throw new AppError(422, 'DATE_IN_FUTURE', 'Cannot log in the future');
    if (date < '2000-01-01') throw new AppError(422, 'DATE_TOO_OLD', 'Date is too old');
  }
}
