import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

/** Finds the repo's ai/prompts directory (works from src/ under ts-jest and from dist/). */
export function findPromptsDir(start: string = __dirname, override?: string): string {
  if (override) return override;
  let dir = start;
  for (let i = 0; i < 8; i += 1) {
    const candidate = join(dir, 'ai', 'prompts');
    if (existsSync(candidate)) return candidate;
    dir = dirname(dir);
  }
  throw new Error('ai/prompts directory not found; set AI_PROMPTS_DIR');
}

/** Loads a versioned prompt, removing leading HTML comments (metadata). */
export function loadPrompt(id: string, dir: string): string {
  const raw = readFileSync(join(dir, `${id}.md`), 'utf8');
  return raw.replace(/^\s*<!--[\s\S]*?-->\s*/, '').trim();
}
