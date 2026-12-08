import { createReadStream } from 'node:fs';
import { createInterface } from 'node:readline';

/** Splits one RFC 4180 record (quotes, escaped quotes, commas inside quotes). */
export function parseCsvRecord(record: string): string[] {
  const out: string[] = [];
  let field = '';
  let quoted = false;
  for (let i = 0; i < record.length; i += 1) {
    const c = record[i];
    if (quoted) {
      if (c === '"' && record[i + 1] === '"') {
        field += '"';
        i += 1;
      } else if (c === '"') quoted = false;
      else field += c;
    } else if (c === '"') quoted = true;
    else if (c === ',') {
      out.push(field);
      field = '';
    } else field += c;
  }
  out.push(field);
  return out;
}

const BOM = new RegExp('^\\uFEFF');
const unbalanced = (s: string) => (s.match(/"/g)?.length ?? 0) % 2 === 1;

/** Streams a CSV file as header-keyed rows (handles quoted multi-line fields). */
export async function* readCsv(path: string): AsyncGenerator<Record<string, string>> {
  const rl = createInterface({ input: createReadStream(path, 'utf8'), crlfDelay: Infinity });
  let header: string[] | null = null;
  let pending = '';
  for await (const line of rl) {
    pending = pending ? `${pending}\n${line}` : line;
    if (unbalanced(pending)) continue;
    const fields = parseCsvRecord(pending.replace(BOM, ''));
    pending = '';
    if (!header) {
      header = fields;
      continue;
    }
    if (fields.length === 1 && fields[0] === '') continue;
    const row: Record<string, string> = {};
    header.forEach((h, i) => (row[h] = fields[i] ?? ''));
    yield row;
  }
}
