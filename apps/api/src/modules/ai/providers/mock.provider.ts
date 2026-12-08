import type { AiInput, AiProvider, AiRawResult, CoachRequest } from './ai-provider';

/**
 * SIMULATED provider for demo mode. It does not look at images. For text it splits
 * the description into items with fixed, wide portion ranges. Every response is
 * flagged isSimulated=true end-to-end and must be shown as such in the UI.
 */
export class MockAiProvider implements AiProvider {
  readonly name = 'mock';
  readonly isSimulated = true;

  analyze(input: AiInput): Promise<AiRawResult> {
    if (input.kind === 'image') {
      return Promise.resolve({
        json: {
          items: [
            {
              label: 'arroz blanco cocido',
              preparation: 'cooked',
              confidence: 'low',
              portionGrams: { min: 100, suggested: 150, max: 250 },
            },
            {
              label: 'pechuga de pollo a la plancha',
              preparation: 'grilled',
              confidence: 'low',
              portionGrams: { min: 80, suggested: 120, max: 180 },
            },
          ],
          warnings: ['POSSIBLE_HIDDEN_FAT'],
        },
        model: 'mock-fixture-v1',
        inputTokens: null,
        outputTokens: null,
      });
    }
    const parts = input.text
      .toLowerCase()
      .split(/,|\by\b|\band\b|\bcon\b|\bwith\b|\+/)
      .map((p) =>
        p
          .replace(/[^\p{L}\p{N}\s]/gu, ' ')
          .replace(/\s+/g, ' ')
          .trim(),
      )
      .filter((p) => p.length >= 3)
      .slice(0, 8);
    return Promise.resolve({
      json: {
        items: parts.map((label) => ({
          label: label.slice(0, 80),
          preparation: 'unknown',
          confidence: 'low',
          portionGrams: { min: 50, suggested: 100, max: 200 },
        })),
        warnings: parts.length === 0 ? ['NO_FOOD_DETECTED'] : [],
      },
      model: 'mock-text-v1',
      inputTokens: null,
      outputTokens: null,
    });
  }

  /**
   * SIMULATED coach: picks one gentle focus from the computed context. It never
   * echoes the system prompt and never states calories.
   */
  coach(request: CoachRequest): Promise<AiRawResult> {
    const en = request.locale.startsWith('en');
    const c = request.context;
    const msg = request.message.toLowerCase();
    let reply: string;
    let suggestions: string[];
    if (/desayun|breakfast/.test(msg)) {
      reply = en
        ? 'A few simple breakfast ideas: yogurt with fruit and oats, whole-grain toast with egg, or a fruit with a handful of nuts. Pick whichever fits your morning.'
        : 'Algunas ideas simples de desayuno: yogur con fruta y avena, tostadas integrales con huevo, o una fruta con un puñado de frutos secos. Elegí la que mejor se adapte a tu mañana.';
      suggestions = en
        ? ['Quick lunch ideas', 'How is my week going?']
        : ['Ideas de almuerzo rápido', '¿Cómo viene mi semana?'];
    } else if (c.daysLogged === 0) {
      reply = en
        ? "I don't see entries in the last few days yet. Logging even one meal a day helps us notice patterns, with no pressure."
        : 'Todavía no veo registros en los últimos días. Anotar aunque sea una comida por día nos ayuda a ver patrones, sin presión.';
      suggestions = en ? ['Breakfast ideas'] : ['Ideas de desayuno'];
    } else if (c.fiberPctOfTarget !== null && c.fiberPctOfTarget < 80) {
      reply = en
        ? `Your week looks consistent: you logged on ${c.daysLogged} of ${c.days} days. One easy idea: add a vegetable or a fruit to one meal a day to bring in more fiber.`
        : `Tu semana viene constante: registraste ${c.daysLogged} de ${c.days} días. Una idea fácil: sumar una verdura o una fruta a una comida por día para tener más fibra.`;
      suggestions = en
        ? ['Fiber-rich snack ideas', 'Breakfast ideas']
        : ['Ideas de colación con fibra', 'Ideas de desayuno'];
    } else if (c.waterPctOfTarget !== null && c.waterPctOfTarget < 80) {
      reply = en
        ? 'Keeping a bottle of water in sight usually helps more than willpower. Want to try it tomorrow?'
        : 'Tener una botella de agua a la vista suele ayudar más que la fuerza de voluntad. ¿Querés probarlo mañana?';
      suggestions = en ? ['How is my week going?'] : ['¿Cómo viene mi semana?'];
    } else {
      reply = en
        ? `You logged on ${c.daysLogged} of ${c.days} days. That consistency is what matters most. Is there a meal of the day you'd like ideas for?`
        : `Registraste ${c.daysLogged} de ${c.days} días. Esa constancia es lo que más suma. ¿Hay alguna comida del día para la que quieras ideas?`;
      suggestions = en
        ? ['Breakfast ideas', 'Quick dinner ideas']
        : ['Ideas de desayuno', 'Ideas de cena rápida'];
    }
    const proposal =
      request.memoryEnabled &&
      /^(soy|no me gusta|me gusta|prefiero|i am|i'm|i don't like|i like|i prefer)\b/i.test(
        request.message.trim(),
      )
        ? request.message.trim().slice(0, 140)
        : null;
    return Promise.resolve({
      json: { reply, suggestions, safetyFlag: 'none', memoryProposal: proposal },
      model: 'mock-coach-v1',
      inputTokens: null,
      outputTokens: null,
    });
  }
}
