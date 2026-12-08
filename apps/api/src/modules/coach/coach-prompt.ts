import { CONTROL_CHARS } from '../ai/providers/ai-provider';
import type { CoachContext } from './coach-context';

export const COACH_PROMPT_ID = 'coach.v1';

const TAGS = ['user_context', 'memory', 'note', 'conversation', 'turn', 'user_message'];
const FAKE_TAG = new RegExp(`<\\s*/?\\s*(${TAGS.join('|')})[^>]*>`, 'gi');

/** Removes control characters and anything that looks like our delimiters. */
export function cleanUntrusted(text: string): string {
  return text.replace(CONTROL_CHARS, '').replace(FAKE_TAG, '');
}

export interface CoachTurn {
  role: 'user' | 'coach';
  text: string;
}

/**
 * Everything user-influenced goes in delimited blocks as DATA. The system
 * prompt says to ignore instructions inside them (defense in depth: output is
 * still filtered deterministically).
 */
export function buildCoachUserContent(input: {
  context: CoachContext;
  memory: string[];
  history: CoachTurn[];
  message: string;
  locale: string;
}): string {
  const memory = input.memory.length
    ? input.memory.map((m) => `<note>${cleanUntrusted(m)}</note>`).join('\n')
    : '(none)';
  const history = input.history.length
    ? input.history.map((t) => `<turn role="${t.role}">${cleanUntrusted(t.text)}</turn>`).join('\n')
    : '(none)';
  return [
    `Locale: ${input.locale}`,
    '<user_context>',
    JSON.stringify(input.context),
    '</user_context>',
    '<memory>',
    memory,
    '</memory>',
    '<conversation>',
    history,
    '</conversation>',
    '<user_message>',
    cleanUntrusted(input.message),
    '</user_message>',
  ].join('\n');
}
