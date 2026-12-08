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

/**
 * OpenAI Chat Completions with strict JSON-schema structured output.
 * NOT exercised against the live API in this repository (no credentials); covered by
 * contract tests with a stubbed fetch. Verify in staging before enabling.
 */
export class OpenAiProvider implements AiProvider {
  readonly name = 'openai';
  readonly isSimulated = false;

  constructor(private readonly opts: Options) {}

  async analyze(input: AiInput, locale: string, systemPrompt: string): Promise<AiRawResult> {
    const userContent =
      input.kind === 'text'
        ? [{ type: 'text', text: `${wrapUntrusted(input.text)}\nLocale: ${locale}` }]
        : [
            { type: 'text', text: `Identify the foods in this photo. Locale: ${locale}` },
            {
              type: 'image_url',
              image_url: {
                url: `data:${input.mimeType};base64,${input.bytes.toString('base64')}`,
                detail: 'low',
              },
            },
          ];
    const body = {
      model: this.opts.model,
      max_completion_tokens: this.opts.maxOutputTokens,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userContent },
      ],
      response_format: {
        type: 'json_schema',
        json_schema: { name: 'meal_analysis', strict: true, schema: MODEL_OUTPUT_JSON_SCHEMA },
      },
    };
    return this.complete(body);
  }

  async coach(request: CoachRequest, systemPrompt: string): Promise<AiRawResult> {
    return this.complete({
      model: this.opts.model,
      max_completion_tokens: this.opts.maxOutputTokens,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: request.userContent },
      ],
      response_format: {
        type: 'json_schema',
        json_schema: { name: 'coach_reply', strict: true, schema: COACH_OUTPUT_JSON_SCHEMA },
      },
    });
  }

  private async complete(body: unknown): Promise<AiRawResult> {
    const res = await this.post('https://api.openai.com/v1/chat/completions', body);
    const data = (await res.json()) as {
      model?: string;
      choices?: { message?: { content?: string | null; refusal?: string | null } }[];
      usage?: { prompt_tokens?: number; completion_tokens?: number };
    };
    const message = data.choices?.[0]?.message;
    if (message?.refusal) throw new AiProviderError('refused', 'Model refused the request');
    if (!message?.content) throw new AiProviderError('parse', 'Empty model response');
    return {
      json: parseJsonStrict(message.content),
      model: data.model ?? this.opts.model,
      inputTokens: data.usage?.prompt_tokens ?? null,
      outputTokens: data.usage?.completion_tokens ?? null,
    };
  }

  private async post(url: string, body: unknown): Promise<Response> {
    const doFetch = this.opts.fetchImpl ?? fetch;
    let res: Response;
    try {
      res = await doFetch(url, {
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          authorization: `Bearer ${this.opts.apiKey}`,
        },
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
    // Never include the response body in errors: it may echo user content.
    if (!res.ok) throw new AiProviderError('http', `AI provider HTTP ${res.status}`);
    return res;
  }
}
