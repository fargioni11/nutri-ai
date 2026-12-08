import { z } from 'zod';
import { SAFETY_CATEGORIES } from './coach-safety';

export const COACH_MESSAGE_MAX = 500;
export const COACH_TURN_MAX = 1200;
export const COACH_HISTORY_MAX = 6;
export const MEMORY_TEXT_MAX = 140;
export const MEMORY_MAX_ITEMS = 20;
export const MEMORY_CONSENT_VERSION = 'coach-memory-2026-12';

export const coachMessageInputSchema = z.object({
  message: z.string().trim().min(1).max(COACH_MESSAGE_MAX),
  history: z
    .array(
      z.object({
        role: z.enum(['user', 'coach']),
        text: z.string().max(COACH_TURN_MAX),
      }),
    )
    .max(COACH_HISTORY_MAX)
    .default([]),
  locale: z.enum(['es-AR', 'en']).optional(),
});
export type CoachMessageInput = z.infer<typeof coachMessageInputSchema>;

/** What the MODEL must return. No numeric fields; extras are stripped. */
export const coachModelOutputSchema = z.object({
  reply: z.string().trim().min(1).max(1200),
  suggestions: z.array(z.string().trim().min(1).max(80)).max(3).default([]),
  safetyFlag: z.enum(['none', ...SAFETY_CATEGORIES]).default('none'),
  memoryProposal: z.string().trim().max(MEMORY_TEXT_MAX).nullable().default(null),
});
export type CoachModelOutput = z.infer<typeof coachModelOutputSchema>;

export const COACH_OUTPUT_JSON_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['reply', 'suggestions', 'safetyFlag', 'memoryProposal'],
  properties: {
    reply: { type: 'string' },
    suggestions: { type: 'array', maxItems: 3, items: { type: 'string' } },
    safetyFlag: { type: 'string', enum: ['none', ...SAFETY_CATEGORIES] },
    memoryProposal: { type: ['string', 'null'] },
  },
} as const;

export const coachReplySchema = z.object({
  /** `safety`: fixed referral written by the backend, not by a model. */
  kind: z.enum(['coach', 'safety']),
  category: z.enum(SAFETY_CATEGORIES).nullable(),
  reply: z.string(),
  suggestions: z.array(z.string()),
  /** Proposed memory note; only when memory is on. Saved only if the person accepts. */
  memoryProposal: z.string().nullable(),
  provider: z.string(),
  isSimulated: z.boolean(),
  /** Coach messages left in the rolling 24 h window (null for referrals). */
  remainingToday: z.number().int().nullable(),
});
export type CoachReply = z.infer<typeof coachReplySchema>;

export const memoryItemSchema = z.object({
  id: z.uuid(),
  text: z.string(),
  createdAt: z.string(),
});
export type MemoryItemDto = z.infer<typeof memoryItemSchema>;

export const coachSettingsSchema = z.object({
  memoryEnabled: z.boolean(),
  consentVersion: z.string().nullable(),
  consentedAt: z.string().nullable(),
  memory: z.array(memoryItemSchema),
  memoryMaxItems: z.number().int(),
  dailyLimit: z.number().int(),
  usedToday: z.number().int(),
  provider: z.string(),
  isSimulated: z.boolean(),
});
export type CoachSettingsDto = z.infer<typeof coachSettingsSchema>;

export const coachSettingsInputSchema = z.object({ memoryEnabled: z.boolean() });

export const memoryInputSchema = z.object({
  text: z.string().trim().min(2).max(MEMORY_TEXT_MAX),
});
