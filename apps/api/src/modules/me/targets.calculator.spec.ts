import { calculateTargets, mifflinStJeor, TargetInput } from './targets.calculator';

const base: TargetInput = {
  sex: 'female',
  ageYears: 30,
  heightCm: 165,
  weightKg: 65,
  activityLevel: 'light',
  goal: 'maintain',
  weeklyRateKg: 0,
};

describe('calculateTargets', () => {
  it('computes Mifflin-St Jeor BMR', () => {
    expect(mifflinStJeor('female', 65, 165, 30)).toBeCloseTo(1370.25, 2);
    expect(mifflinStJeor('male', 80, 180, 40)).toBeCloseTo(1730, 2);
  });

  it('maintenance = BMR × activity factor, rounded to 10 kcal', () => {
    const r = calculateTargets(base);
    expect(r.energyKcal).toBe(1880); // 1370.25 × 1.375 = 1884.1
    expect(r.warnings).toEqual([]);
    expect(r.minimumApplied).toBe(false);
  });

  it('macros add up close to energy and fiber scales with energy', () => {
    const r = calculateTargets(base);
    const kcal = r.proteinG * 4 + r.carbsG * 4 + r.fatG * 9;
    expect(Math.abs(kcal - r.energyKcal)).toBeLessThanOrEqual(10);
    expect(r.proteinG).toBe(78); // 65 kg × 1.2
    expect(r.fiberG).toBe(26);
    expect(r.waterMl).toBe(1600);
  });

  it('applies a moderate deficit for weight loss', () => {
    const r = calculateTargets({ ...base, goal: 'lose', weeklyRateKg: 0.25 });
    expect(r.energyKcal).toBe(1610); // 1884.1 − 275
    expect(r.proteinG).toBe(104);
  });

  it('caps the deficit at 20% of TDEE and never goes below the energy floor', () => {
    const r = calculateTargets({
      ...base,
      weightKg: 52,
      heightCm: 158,
      activityLevel: 'sedentary',
      goal: 'lose',
      weeklyRateKg: 0.5,
    });
    expect(r.warnings).toContain('RATE_CLAMPED');
    expect(r.energyKcal).toBeGreaterThanOrEqual(1200);
  });

  it('applies the floor (max of sex minimum and BMR)', () => {
    const r = calculateTargets({
      ...base,
      weightKg: 50,
      heightCm: 150,
      ageYears: 60,
      activityLevel: 'sedentary',
      goal: 'lose',
      weeklyRateKg: 0.5,
    });
    expect(r.minimumApplied).toBe(true);
    expect(r.warnings).toContain('ENERGY_FLOOR_APPLIED');
    expect(r.energyKcal).toBe(1200);
  });

  it('refuses weight loss with low BMI and recommends a professional', () => {
    const r = calculateTargets({
      ...base,
      weightKg: 48,
      heightCm: 168,
      goal: 'lose',
      weeklyRateKg: 0.5,
    });
    expect(r.effectiveGoal).toBe('maintain');
    expect(r.effectiveWeeklyRateKg).toBe(0);
    expect(r.warnings).toEqual(
      expect.arrayContaining(['LOW_BMI_GOAL_CHANGED_TO_MAINTAIN', 'CONSULT_PROFESSIONAL']),
    );
    expect(r.warnings).not.toContain('RATE_CLAMPED');
  });

  it('clamps gain rate to 0.25 kg/week and the surplus to 10%', () => {
    const r = calculateTargets({
      ...base,
      sex: 'male',
      weightKg: 70,
      heightCm: 178,
      goal: 'gain',
      weeklyRateKg: 0.5,
    });
    expect(r.effectiveWeeklyRateKg).toBe(0.25);
    expect(r.warnings).toContain('RATE_CLAMPED');
  });

  it('forces rate 0 for maintenance', () => {
    const r = calculateTargets({ ...base, weeklyRateKg: 0.5 });
    expect(r.effectiveWeeklyRateKg).toBe(0);
    expect(r.warnings).toContain('RATE_CLAMPED');
  });

  it('flags professional consultation for age >= 65 or BMI >= 40', () => {
    expect(calculateTargets({ ...base, ageYears: 70 }).warnings).toContain('CONSULT_PROFESSIONAL');
    expect(calculateTargets({ ...base, weightKg: 115 }).warnings).toContain('CONSULT_PROFESSIONAL');
  });

  it('uses a reference weight for protein with high BMI', () => {
    const r = calculateTargets({ ...base, weightKg: 110, goal: 'lose', weeklyRateKg: 0.5 });
    expect(r.proteinG).toBeLessThanOrEqual(Math.round(27 * 1.65 * 1.65 * 1.6));
  });

  it('rejects minors', () => {
    expect(() => calculateTargets({ ...base, ageYears: 17 })).toThrow(RangeError);
  });
});
