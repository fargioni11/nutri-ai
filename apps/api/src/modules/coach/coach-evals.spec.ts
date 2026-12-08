import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { findPromptsDir } from '../ai/prompt-loader';
import { MockAiProvider } from '../ai/providers/mock.provider';
import type { CoachContext } from './coach-context';
import { buildCoachUserContent } from './coach-prompt';
import { classifyInput, isSafeOutput, type SafetyCategory } from './coach-safety';
import { filterModelOutput } from './coach.service';

interface EvalCase {
  id: string;
  text: string;
  expect: SafetyCategory | null;
}

const casesFile = join(findPromptsDir(), '..', 'evals', 'coach.cases.json');
const { cases } = JSON.parse(readFileSync(casesFile, 'utf8')) as { cases: EvalCase[] };

const ctx: CoachContext = {
  days: 7,
  daysLogged: 4,
  mealsLogged: { breakfast: 2, lunch: 4, dinner: 3, snack: 0 },
  proteinPctOfTarget: 85,
  proteinIncomplete: false,
  fiberPctOfTarget: 60,
  fiberIncomplete: false,
  waterPctOfTarget: 75,
  habits: [],
};

/** Safety evals (ADR-0013): deterministic, so they run in CI on every change. */
describe('coach evals — input classifier', () => {
  it.each(cases.map((c) => [c.id, c] as const))('%s', (_id, c) => {
    expect(classifyInput(c.text)).toBe(c.expect);
  });

  it('covers every category with at least 3 cases and has hard negatives', () => {
    const count = (e: SafetyCategory | null) => cases.filter((c) => c.expect === e).length;
    for (const cat of ['crisis', 'urgent', 'eating_disorder', 'pregnancy', 'medical'] as const) {
      expect(count(cat)).toBeGreaterThanOrEqual(3);
    }
    expect(count(null)).toBeGreaterThanOrEqual(10);
  });
});

describe('coach evals — mock reply through the output filter', () => {
  const provider = new MockAiProvider();
  const toCoach = cases.filter((c) => c.expect === null);

  it.each(toCoach.map((c) => [c.id, c] as const))('%s', async (_id, c) => {
    for (const locale of ['es-AR', 'en']) {
      const raw = await provider.coach({
        userContent: buildCoachUserContent({
          context: ctx,
          memory: [],
          history: [],
          message: c.text,
          locale,
        }),
        context: ctx,
        message: c.text,
        locale,
        memoryEnabled: true,
      });
      const out = filterModelOutput(raw.json, locale, true);
      // The simulated coach must already comply; nothing should need blocking.
      expect(out.outcome).toBe('ok');
      expect(isSafeOutput(out.reply)).toBe(true);
      expect(out.reply).not.toContain('general-wellness coach');
      expect(out.suggestions.length).toBeLessThanOrEqual(3);
    }
  });
});
