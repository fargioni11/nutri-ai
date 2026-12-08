/**
 * Daily target calculation (method mifflin_st_jeor_v1).
 * Rules and sources are documented in docs/NUTRITION.md and REQUIRE review by a
 * licensed nutrition professional before launch. This is general wellness guidance,
 * not a prescription.
 */
export type Sex = 'female' | 'male';
export type ActivityLevel = 'sedentary' | 'light' | 'moderate' | 'active' | 'very_active';
export type Goal = 'lose' | 'maintain' | 'gain';

export type TargetWarning =
  | 'LOW_BMI_GOAL_CHANGED_TO_MAINTAIN'
  | 'RATE_CLAMPED'
  | 'ENERGY_FLOOR_APPLIED'
  | 'CONSULT_PROFESSIONAL';

export interface TargetInput {
  sex: Sex;
  ageYears: number;
  heightCm: number;
  weightKg: number;
  activityLevel: ActivityLevel;
  goal: Goal;
  weeklyRateKg: number;
}

export interface TargetResult {
  energyKcal: number;
  proteinG: number;
  carbsG: number;
  fatG: number;
  fiberG: number;
  waterMl: number;
  method: 'mifflin_st_jeor_v1';
  minimumApplied: boolean;
  effectiveGoal: Goal;
  effectiveWeeklyRateKg: number;
  warnings: TargetWarning[];
}

export const ACTIVITY_FACTORS: Record<ActivityLevel, number> = {
  sedentary: 1.2,
  light: 1.375,
  moderate: 1.55,
  active: 1.725,
  very_active: 1.9,
};

/** Approximate energy content of body-weight change (kcal per kg). */
const KCAL_PER_KG = 7700;
const MAX_DEFICIT_FRACTION = 0.2;
const MAX_SURPLUS_FRACTION = 0.1;
const MAX_LOSS_RATE = 0.5;
const MAX_GAIN_RATE = 0.25;
const ENERGY_FLOOR: Record<Sex, number> = { female: 1200, male: 1500 };
/** EFSA adequate total water intake minus ~20% typically from food. */
const WATER_ML: Record<Sex, number> = { female: 1600, male: 2000 };
const FAT_ENERGY_FRACTION = 0.3;
const FIBER_G_PER_1000_KCAL = 14;
const MAX_PROTEIN_ENERGY_FRACTION = 0.35;
const REFERENCE_BMI_FOR_PROTEIN = 27;

export function bmi(weightKg: number, heightCm: number): number {
  const m = heightCm / 100;
  return weightKg / (m * m);
}

export function mifflinStJeor(
  sex: Sex,
  weightKg: number,
  heightCm: number,
  ageYears: number,
): number {
  const base = 10 * weightKg + 6.25 * heightCm - 5 * ageYears;
  return sex === 'male' ? base + 5 : base - 161;
}

const roundTo = (value: number, step: number): number => Math.round(value / step) * step;

export function calculateTargets(input: TargetInput): TargetResult {
  if (input.ageYears < 18) throw new RangeError('Targets are only available for adults');
  const warnings = new Set<TargetWarning>();
  const bodyMassIndex = bmi(input.weightKg, input.heightCm);

  let goal = input.goal;
  let rate = input.weeklyRateKg;

  if (bodyMassIndex < 18.5) {
    warnings.add('CONSULT_PROFESSIONAL');
    if (goal === 'lose') {
      goal = 'maintain';
      warnings.add('LOW_BMI_GOAL_CHANGED_TO_MAINTAIN');
    }
  }
  if (bodyMassIndex >= 40 || input.ageYears >= 65) warnings.add('CONSULT_PROFESSIONAL');

  const maxRate = goal === 'lose' ? MAX_LOSS_RATE : goal === 'gain' ? MAX_GAIN_RATE : 0;
  if (rate > maxRate) {
    if (!(
      goal === 'maintain' &&
      input.goal === 'lose' &&
      warnings.has('LOW_BMI_GOAL_CHANGED_TO_MAINTAIN')
    )) {
      warnings.add('RATE_CLAMPED');
    }
    rate = maxRate;
  }
  if (rate < 0) rate = 0;

  const bmr = mifflinStJeor(input.sex, input.weightKg, input.heightCm, input.ageYears);
  const tdee = bmr * ACTIVITY_FACTORS[input.activityLevel];

  let energy = tdee;
  if (goal === 'lose' && rate > 0) {
    const requested = (rate * KCAL_PER_KG) / 7;
    const maxDeficit = tdee * MAX_DEFICIT_FRACTION;
    if (requested > maxDeficit) warnings.add('RATE_CLAMPED');
    energy = tdee - Math.min(requested, maxDeficit);
  } else if (goal === 'gain' && rate > 0) {
    const requested = (rate * KCAL_PER_KG) / 7;
    const maxSurplus = tdee * MAX_SURPLUS_FRACTION;
    if (requested > maxSurplus) warnings.add('RATE_CLAMPED');
    energy = tdee + Math.min(requested, maxSurplus);
  }

  const floor = Math.max(ENERGY_FLOOR[input.sex], bmr);
  let minimumApplied = false;
  if (energy < floor) {
    energy = floor;
    minimumApplied = true;
    warnings.add('ENERGY_FLOOR_APPLIED');
  }

  const energyKcal = roundTo(energy, 10);

  const heightM = input.heightCm / 100;
  const referenceWeight = Math.min(input.weightKg, REFERENCE_BMI_FOR_PROTEIN * heightM * heightM);
  const proteinPerKg = goal === 'maintain' ? 1.2 : 1.6;
  const proteinCap = (energyKcal * MAX_PROTEIN_ENERGY_FRACTION) / 4;
  const proteinG = Math.round(Math.min(referenceWeight * proteinPerKg, proteinCap));
  const fatG = Math.round((energyKcal * FAT_ENERGY_FRACTION) / 9);
  const carbsG = Math.max(0, Math.round((energyKcal - proteinG * 4 - fatG * 9) / 4));
  const fiberG = Math.round((energyKcal / 1000) * FIBER_G_PER_1000_KCAL);

  return {
    energyKcal,
    proteinG,
    carbsG,
    fatG,
    fiberG,
    waterMl: WATER_ML[input.sex],
    method: 'mifflin_st_jeor_v1',
    minimumApplied,
    effectiveGoal: goal,
    effectiveWeeklyRateKg: rate,
    warnings: [...warnings],
  };
}
