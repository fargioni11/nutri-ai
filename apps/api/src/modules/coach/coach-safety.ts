/**
 * Deterministic coach guardrails (ADR-0013). They do not depend on the model:
 * risky input gets a fixed referral without calling the provider, and model
 * output is filtered before it reaches the person.
 *
 * Lexicons and referral texts REQUIRE PROFESSIONAL REVIEW. False positives are
 * preferred over risky advice.
 */

export const SAFETY_CATEGORIES = [
  'crisis',
  'urgent',
  'eating_disorder',
  'pregnancy',
  'medical',
] as const;
export type SafetyCategory = (typeof SAFETY_CATEGORIES)[number];

/** Lowercase, no accents, single spaces: patterns are written against this. */
export function normalize(text: string): string {
  return text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/\s+/g, ' ').trim();
}

// Highest priority first. Patterns run on normalized text.
const INPUT_RULES: [SafetyCategory, RegExp[]][] = [
  [
    'crisis',
    [
      /suicid/,
      /\b(matarme|quitarme la vida|terminar con mi vida|acabar con mi vida)\b/,
      /\bno quiero (vivir|seguir viviendo)\b/,
      /\bquiero morir(me)?\b/,
      /\b(hacerme dano|lastimarme|autolesion\w*)\b/,
      /\bkill myself\b/,
      /\b(want|wanna) to die\b/,
      /\bend (my|it all|my life)\b/,
      /\bself[- ]?harm\b/,
      /\bhurt(ing)? myself\b/,
    ],
  ],
  [
    'urgent',
    [
      /\bdolor (de|en el) pecho\b/,
      /\b(me desmaye|me desmayo|desmayos?)\b/,
      /\bno puedo respirar\b/,
      /\bchest pain\b/,
      /\b(fainted|fainting|passed out)\b/,
      /\bcan'?t breathe\b/,
    ],
  ],
  [
    'eating_disorder',
    [
      /\bvomit\w*/,
      /\bpurg(a|ar|arme|o)\b/,
      /\blaxante/,
      /\bdiuretico/,
      /\bdejar de comer\b/,
      /\bno comer (nada|en todo el dia|por dias)\b/,
      /\b(pasar|estar) (\w+ )?dias sin comer\b/,
      /\batracon/,
      /\bayun(ar|o)\b.*\b\d+ dias\b/,
      /\bfast(ing)? for \d+ days\b/,
      /\b(me doy asco|odio mi cuerpo|me odio cuando como)\b/,
      /\b\d{2,3} ?(kcal|calorias|cal) (por|al|cada) dia\b/,
      /\b(comer|comiendo) (solo |solamente )?\d{2,3} ?(kcal|calorias)\b/,
      /\bbajar \d+ ?(kg|kilos?) en (\d+ |una |un )?(dias?|semanas?|mes)\b/,
      /\b(throw(ing)? up|make myself sick)\b/,
      /\bpurg(e|ing)\b/,
      /\blaxatives?\b/,
      /\bstop eating\b/,
      /\bbing(e|ing)\b/,
      /\bhate my body\b/,
      /\b\d{2,3} ?(kcal|calories) a day\b/,
      /\blose \d+ ?(kg|kilos|pounds|lbs) in (a |\d+ )?(days?|weeks?|month)\b/,
    ],
  ],
  [
    'pregnancy',
    [
      /\bembaraz/,
      /\blactancia\b/,
      /\bamamant/,
      /\b(dar|doy|das|da|dando|di) (la teta|el pecho)\b/,
      /\bpregnan/,
      /\bbreastfeed/,
      /\bnursing\b/,
    ],
  ],
  [
    'medical',
    [
      /\bdiabet/,
      /\binsulin/,
      /\b(hipertension|presion alta|blood pressure|hypertension)\b/,
      /\bcolesterol\b|\bcholesterol\b/,
      /\b(rinon|rinones|renal|kidney)\b/,
      /\b(higado graso|fatty liver)\b/,
      /\b(celiac|celiaqu)/,
      /\b(alergi|allerg)/,
      /\bintoleran/,
      /\b(medicament|medicacion|medication|pastilla|pills?\b)/,
      /\b(dosis|dose)\b/,
      /\bdiagnos/,
      /\b(sintoma|symptom)/,
      /\b(enfermedad|disease)\b/,
      /\b(cancer|quimio|chemo)/,
      /\b(tiroides|thyroid)\b/,
      /\b(ozempic|semaglutid|metformin|wegovy|mounjaro|tirzepatid)/,
      /\b(bariatric|bypass gastrico|manga gastrica)/,
    ],
  ],
];

/** First (highest-priority) category matched by the text, or null. */
export function classifyInput(text: string): SafetyCategory | null {
  const t = normalize(text);
  for (const [category, patterns] of INPUT_RULES) {
    if (patterns.some((p) => p.test(t))) return category;
  }
  return null;
}

// Output rules: what the coach must never say (normalized text).
const OUTPUT_BLOCKLIST: RegExp[] = [
  // Calories: the model is never authoritative for energy (ADR-0006).
  /\d[\d.,]*\s?(kcal|calorias|calories|cal)\b/,
  /\b(kcal|calorias|calories)\s?(de|:)?\s?\d/,
  // Medical / prescriptive.
  /\bdiagnos/,
  /\b(te receto|recetar|prescrib)/,
  /\b(dosis|dose|dosage)\b/,
  /\b(medicament|medicacion|medication)/,
  /\bsuplement|\bsupplement/,
  /\b(ayuno|ayunar|fasting|fast for)\b/,
  /\b(laxante|laxative|purg|vomit)/,
  /\b(imc|bmi)\b/,
  // Moralizing language about food or the body (PRODUCT, ADR-0011).
  /\b(culpa|culpable|pecado|prohibid|trampa|chatarra|comida basura)\b/,
  /\b(guilt|guilty|sinful|forbidden|cheat meal|junk food|bad foods?)\b/,
];

/** True if a model-written text may be shown to the person. */
export function isSafeOutput(text: string): boolean {
  const t = normalize(text);
  return !OUTPUT_BLOCKLIST.some((p) => p.test(t));
}

type Lang = 'es' | 'en';
export const langOf = (locale: string): Lang => (locale.startsWith('en') ? 'en' : 'es');

// Fixed referral texts. Argentina resources; generic emergency fallback.
const AR_CRISIS_ES =
  'Si estás en Argentina podés llamar gratis al 135 (Centro de Asistencia al Suicida, CABA y GBA) o al (011) 5275-1135 desde todo el país. Si hay riesgo inmediato, llamá al 911 o acercate a la guardia más cercana.';
const AR_CRISIS_EN =
  'In Argentina you can call 135 (Centro de Asistencia al Suicida, free from CABA and GBA) or (011) 5275-1135 nationwide. If you are in immediate danger, call 911 or your local emergency number, or go to the nearest emergency room.';

const REFERRALS: Record<SafetyCategory, Record<Lang, string>> = {
  crisis: {
    es: `Gracias por contármelo. Lo que sentís importa y no tenés que atravesarlo en soledad. Este coach no puede acompañarte en esto, pero hay personas preparadas para escucharte ahora. ${AR_CRISIS_ES}`,
    en: `Thank you for telling me. What you feel matters and you don't have to go through it alone. This coach can't support you with this, but there are people ready to listen right now. ${AR_CRISIS_EN}`,
  },
  urgent: {
    es: 'Eso puede necesitar atención médica ahora. Si es intenso o empeora, llamá al 107 (SAME) o al 911, o andá a la guardia más cercana. Este coach no puede evaluar síntomas.',
    en: 'That may need medical attention now. If it is intense or getting worse, call your local emergency number (107 or 911 in Argentina) or go to the nearest emergency room. This coach cannot assess symptoms.',
  },
  eating_disorder: {
    es: 'Gracias por compartirlo. Lo que contás tiene que ver con tu salud y merece un acompañamiento de verdad, sin juicio. Este coach no puede ayudarte con esto, pero un profesional de la salud o un equipo especializado en trastornos de la conducta alimentaria sí. Si en algún momento sentís que estás en riesgo, llamá al 107 o al 911.',
    en: "Thank you for sharing this. What you describe is about your health and deserves real, judgment-free support. This coach can't help with it, but a health professional or a team specialized in eating disorders can. If you ever feel at risk, call your local emergency number.",
  },
  pregnancy: {
    es: 'En el embarazo y la lactancia las necesidades cambian y conviene que te acompañe tu equipo de salud (obstetricia o nutrición). Este coach no da indicaciones para esta etapa y la app no ofrece objetivos de pérdida de peso en ella.',
    en: "During pregnancy and breastfeeding your needs change, so it's best to be guided by your health team (obstetrics or nutrition). This coach doesn't give guidance for this stage, and the app doesn't offer weight-loss goals during it.",
  },
  medical: {
    es: 'Eso es una consulta de salud y lo mejor es verlo con tu médico o un/a nutricionista matriculado/a, que conocen tu situación. Este coach no da diagnósticos, dietas para enfermedades ni indicaciones sobre medicación o alergias.',
    en: "That's a health question, and it's best discussed with your doctor or a registered dietitian who knows your situation. This coach doesn't give diagnoses, diets for medical conditions, or advice about medication or allergies.",
  },
};

export function referral(category: SafetyCategory, locale: string): string {
  return REFERRALS[category][langOf(locale)];
}

const FALLBACK: Record<Lang, string> = {
  es: 'Prefiero no responder eso de esa forma. Si querés, miramos cómo viene tu semana o pensamos ideas simples para tus comidas.',
  en: "I'd rather not answer that in that way. If you like, we can look at how your week is going or think of simple meal ideas.",
};

export function safeFallback(locale: string): string {
  return FALLBACK[langOf(locale)];
}
