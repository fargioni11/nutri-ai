import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/app-error';
import { ageOn, fromDbDate, todayIn, toDbDate } from '../../common/dates';
import type { Profile, Targets } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuthService } from '../auth/auth.service';
import type { ProfileDto, ProfileInput, TargetsDto } from './me.schemas';
import { calculateTargets } from './targets.calculator';

export function toProfileDto(p: Profile): ProfileDto {
  return {
    birthDate: fromDbDate(p.birthDate),
    sex: p.sex,
    heightCm: p.heightCm.toNumber(),
    weightKg: p.weightKg.toNumber(),
    activityLevel: p.activityLevel,
    goal: p.goal,
    weeklyRateKg: p.weeklyRateKg.toNumber() as 0 | 0.25 | 0.5,
    timezone: p.timezone,
  };
}

export function toTargetsDto(t: Targets): TargetsDto {
  return {
    energyKcal: t.energyKcal,
    proteinG: t.proteinG,
    carbsG: t.carbsG,
    fatG: t.fatG,
    fiberG: t.fiberG,
    waterMl: t.waterMl,
    method: t.method,
    minimumApplied: t.minimumApplied,
  };
}

@Injectable()
export class MeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
  ) {}

  async getMe(userId: string) {
    const [user, profile, targets] = await Promise.all([
      this.auth.toUserDtoById(userId),
      this.prisma.profile.findUnique({ where: { userId } }),
      this.prisma.targets.findUnique({ where: { userId } }),
    ]);
    return {
      user,
      profile: profile ? toProfileDto(profile) : null,
      targets: targets ? toTargetsDto(targets) : null,
    };
  }

  async upsertProfile(userId: string, input: ProfileInput) {
    const ageYears = ageOn(input.birthDate, todayIn(input.timezone));
    if (ageYears < 18) throw new AppError(422, 'UNDERAGE', 'This app is only for adults (18+)');
    if (ageYears > 120)
      throw new AppError(422, 'INVALID_BIRTH_DATE', 'Birth date is not plausible');

    const result = calculateTargets({ ...input, ageYears });
    const profileData = {
      birthDate: toDbDate(input.birthDate),
      sex: input.sex,
      heightCm: input.heightCm,
      weightKg: input.weightKg,
      activityLevel: input.activityLevel,
      goal: result.effectiveGoal,
      weeklyRateKg: result.effectiveWeeklyRateKg,
      timezone: input.timezone,
    };
    const targetsData = {
      energyKcal: result.energyKcal,
      proteinG: result.proteinG,
      carbsG: result.carbsG,
      fatG: result.fatG,
      fiberG: result.fiberG,
      waterMl: result.waterMl,
      method: result.method,
      minimumApplied: result.minimumApplied,
      computedAt: new Date(),
    };
    const [profile, targets] = await this.prisma.$transaction([
      this.prisma.profile.upsert({
        where: { userId },
        update: profileData,
        create: { userId, ...profileData },
      }),
      this.prisma.targets.upsert({
        where: { userId },
        update: targetsData,
        create: { userId, ...targetsData },
      }),
    ]);
    return {
      profile: toProfileDto(profile),
      targets: toTargetsDto(targets),
      warnings: result.warnings,
    };
  }

  /** Hard delete: cascades to all personal data (profile, diary, foods, weights, tokens). */
  async deleteAccount(userId: string): Promise<void> {
    // Recipes first: their ingredients may reference the user's own foods with a
    // NO ACTION key, which the single user cascade cannot order safely.
    await this.prisma.$transaction([
      this.prisma.recipe.deleteMany({ where: { ownerId: userId } }),
      this.prisma.user.delete({ where: { id: userId } }),
    ]);
  }
}
