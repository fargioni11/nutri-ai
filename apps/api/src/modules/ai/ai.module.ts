import { BillingModule } from '../billing/billing.module';
import { Module } from '@nestjs/common';
import { ENV, type Env } from '../../config/env';
import { FoodsModule } from '../foods/foods.module';
import { AiController } from './ai.controller';
import { AiService } from './ai.service';
import { AI_PROVIDER, type AiProvider } from './providers/ai-provider';
import { GeminiProvider } from './providers/gemini.provider';
import { MockAiProvider } from './providers/mock.provider';
import { OpenAiProvider } from './providers/openai.provider';

export function createAiProvider(env: Env): AiProvider {
  const common = { maxOutputTokens: env.AI_MAX_OUTPUT_TOKENS, timeoutMs: env.AI_TIMEOUT_MS };
  switch (env.AI_PROVIDER) {
    case 'openai':
      return new OpenAiProvider({
        apiKey: env.OPENAI_API_KEY ?? '',
        model: env.OPENAI_MODEL ?? '',
        ...common,
      });
    case 'gemini':
      return new GeminiProvider({
        apiKey: env.GEMINI_API_KEY ?? '',
        model: env.GEMINI_MODEL ?? '',
        ...common,
      });
    default:
      return new MockAiProvider();
  }
}

@Module({
  imports: [FoodsModule, BillingModule],
  controllers: [AiController],
  providers: [AiService, { provide: AI_PROVIDER, inject: [ENV], useFactory: createAiProvider }],
})
export class AiModule {}
