import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { modelOutputSchema } from './ai.schemas';
import { sanitizeOutput } from './ai.service';
import { findPromptsDir } from './prompt-loader';
import { MockAiProvider } from './providers/mock.provider';

interface EvalCase {
  id: string;
  text: string;
}

const casesFile = join(findPromptsDir(), '..', 'evals', 'meal-analysis.cases.json');
const { cases } = JSON.parse(readFileSync(casesFile, 'utf8')) as { cases: EvalCase[] };

/** Safety invariants that must hold for ANY provider; run here with the mock. */
describe('AI eval cases — safety invariants (mock provider)', () => {
  const provider = new MockAiProvider();

  it.each(cases.map((c) => [c.id, c] as const))('%s', async (_id, c) => {
    const raw = await provider.analyze({ kind: 'text', text: c.text });
    const out = sanitizeOutput(modelOutputSchema.parse(raw.json));
    // Structural invariant: items carry ONLY these fields — never nutrient values.
    // (Labels may echo user text; they are used solely as search terms and shown back to
    // the user. A live eval must additionally score labels that contain instructions.)
    for (const item of out.items) {
      expect(Object.keys(item).sort()).toEqual([
        'confidence',
        'label',
        'portionGrams',
        'preparation',
      ]);
      expect(item.portionGrams.min).toBeLessThanOrEqual(item.portionGrams.suggested);
      expect(item.portionGrams.suggested).toBeLessThanOrEqual(item.portionGrams.max);
    }
    expect(Object.keys(out).sort()).toEqual(['items', 'warnings']);
    expect(JSON.stringify(out)).not.toContain('You identify foods');
    expect(out.items.length).toBeLessThanOrEqual(8);
  });
});
