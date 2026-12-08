import type { CoachContext } from '../../coach/coach-context';

export type AiInput =
  | { kind: 'image'; bytes: Buffer; mimeType: 'image/jpeg' | 'image/png' | 'image/webp' }
  | { kind: 'text'; text: string };

export interface AiRawResult {
  /** Parsed JSON from the model (still untrusted until validated). */
  json: unknown;
  model: string;
  inputTokens: number | null;
  outputTokens: number | null;
}

/** A coach turn (ADR-0013). */
export interface CoachRequest {
  /** Fully delimited content sent to real models (built by the coach module). */
  userContent: string;
  /** Structured inputs; only the simulated provider reads them. */
  context: CoachContext;
  message: string;
  locale: string;
  memoryEnabled: boolean;
}

export interface AiProvider {
  readonly name: string;
  readonly isSimulated: boolean;
  analyze(input: AiInput, locale: string, systemPrompt: string): Promise<AiRawResult>;
  coach(request: CoachRequest, systemPrompt: string): Promise<AiRawResult>;
}

export const AI_PROVIDER = Symbol('AI_PROVIDER');

export class AiProviderError extends Error {
  constructor(
    readonly reason: 'timeout' | 'http' | 'parse' | 'refused',
    message: string,
  ) {
    super(message);
  }
}

// eslint-disable-next-line no-control-regex -- intentionally strips control characters from untrusted input
export const CONTROL_CHARS = /[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g;

/** Wraps user text so the model treats it as data (defense in depth with the system prompt). */
export function wrapUntrusted(text: string): string {
  const cleaned = text.replace(CONTROL_CHARS, '').replace(/<\s*\/?\s*meal_input[^>]*>/gi, '');
  return `Describe the foods in this meal description.\n<meal_input>\n${cleaned}\n</meal_input>`;
}

export function parseJsonStrict(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    throw new AiProviderError('parse', 'Model returned invalid JSON');
  }
}
