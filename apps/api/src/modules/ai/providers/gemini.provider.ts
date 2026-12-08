import {
  AiProviderError,
  parseJsonStrict,
  wrapUntrusted,
  type AiInput,
  type AiProvider,
  type AiRawResult,
  type CoachRequest,
} from './ai-provider';
import { MODEL_OUTPUT_JSON_SCHEMA } from '../ai.schemas';
import { COACH_OUTPUT_JSON_SCHEMA } from '../../coach/coach.schemas';

interface Options {
  apiKey: string;
  model: string;
  maxOutputTokens: number;
  timeoutMs: number;
  fetchImpl?: typeof fetch;
}

/** Converts our JSON schema to the OpenAPI subset accepted by Gemini's responseSchema. */
function toGeminiSchema(schema: unknown): unknown {
  if (Array.isArray(schema)) return schema.map(toGeminiSchema);
  if (schema && typeof schema === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(schema)) {
      if (k === 'additionalProperties' || k === 'maxItems') continue;
      // JSON-schema nullable union → OpenAPI `nullable`.
      if (k === 'type' && Array.isArray(v)) {
        out.type = v.find((t) => t !== 'null');
        if (v.includes('null')) out.nullable = true;
        continue;
      }
      out[k] = toGeminiSchema(v);
    }
    return out;
  }
  return schema;
}

/**
 * Google Gemini generateContent with JSON response schema.
 * NOT exercised against the live API in this repository (no credentials); covered by
 * contract tests with a stubbed fetch. Verify in staging before enabling.
 */
export { toGeminiSchema };

export class GeminiProvider implements AiProvider {
  readonly name = 'gemini';
  readonly isSimulated = false;

  constructor(private readonly opts: Options) {}

  async analyze(input: AiInput, locale: string, systemPrompt: string): Promise<AiRawResult> {
    const parts =
      input.kind === 'text'
        ? [{ text: `${wrapUntrusted(input.text)}\nLocale: ${locale}` }]
        : [
            { text: `Identify the foods in this photo. Locale: ${locale}` },
            { inline_data: { mime_type: input.mimeType, data: input.bytes.toString('base64') } },
          ];
    const body = {
      system_instruction: { parts: [{ text: systemPrompt }] },
      contents: [{ role: 'user', parts }],
      generationConfig: {
        responseMimeType: 'application/json',
        responseSchema: toGeminiSchema(MODEL_OUTPUT_JSON_SCHEMA),
        maxOutputTokens: this.opts.maxOutputTokens,
        temperature: 0.2,
      },
    };
    return this.generate(body);
  }

  async coach(request: CoachRequest, systemPrompt: string): Promise<AiRawResult> {
    return this.generate({
      system_instruction: { parts: [{ text: systemPrompt }] },
      contents: [{ role: 'user', parts: [{ text: request.userContent }] }],
      generationConfig: {
        responseMimeType: 'application/json',
        responseSchema: toGeminiSchema(COACH_OUTPUT_JSON_SCHEMA),
        maxOutputTokens: this.opts.maxOutputTokens,
        temperature: 0.4,
      },
    });
  }

  private async generate(body: unknown): Promise<AiRawResult> {
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(this.opts.model)}:generateContent`;
    const doFetch = this.opts.fetchImpl ?? fetch;
    let res: Response;
    try {
      res = await doFetch(url, {
        method: 'POST',
        headers: { 'content-type': 'application/json', 'x-goog-api-key': this.opts.apiKey },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(this.opts.timeoutMs),
      });
    } catch (e) {
      const timeout = e instanceof Error && (e.name === 'TimeoutError' || e.name === 'AbortError');
      throw new AiProviderError(
        timeout ? 'timeout' : 'http',
        timeout ? 'AI provider timeout' : 'AI provider unreachable',
      );
    }
    if (!res.ok) throw new AiProviderError('http', `AI provider HTTP ${res.status}`);
    const data = (await res.json()) as {
      candidates?: { content?: { parts?: { text?: string }[] }; finishReason?: string }[];
      usageMetadata?: { promptTokenCount?: number; candidatesTokenCount?: number };
      modelVersion?: string;
    };
    const cand = data.candidates?.[0];
    if (cand?.finishReason === 'SAFETY')
      throw new AiProviderError('refused', 'Model refused the request');
    const text = cand?.content?.parts?.map((p) => p.text ?? '').join('') ?? '';
    if (!text) throw new AiProviderError('parse', 'Empty model response');
    return {
      json: parseJsonStrict(text),
      model: data.modelVersion ?? this.opts.model,
      inputTokens: data.usageMetadata?.promptTokenCount ?? null,
      outputTokens: data.usageMetadata?.candidatesTokenCount ?? null,
    };
  }
}
