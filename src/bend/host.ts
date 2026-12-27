import kernel, { type BendList, type BendUnits } from './kernel.mjs';

export function unitsOf(text: string): BendUnits {
  let list: BendUnits = { $: 'Nil' };
  for (let i = text.length - 1; i >= 0; i--) {
    list = { $: 'Con', head: text.charCodeAt(i), tail: list };
  }
  return list;
}

export function stringOf(units: BendUnits): string {
  let text = '';
  let cursor: BendUnits = units;
  while (cursor.$ === 'Con') {
    text += String.fromCharCode(cursor.head);
    cursor = cursor.tail;
  }
  return text;
}

function numbersOf(units: BendUnits): number[] {
  const out: number[] = [];
  let cursor: BendUnits = units;
  while (cursor.$ === 'Con') {
    out.push(cursor.head);
    cursor = cursor.tail;
  }
  return out;
}

export function listOfNumbers(values: readonly number[]): BendList<number> {
  return values.reduceRight<BendUnits>((tail, head) => ({ $: 'Con', head, tail }), { $: 'Nil' });
}

export function firstCharCodeUnit(text: string): number {
  return kernel.first_code_unit(unitsOf(text.slice(0, 2)));
}

// Non-tail calls in the generated JS consume stack. Never pass a whole
// serialized index to one. Keep real pairs together, including at a cut.
const BLOCK = 512;

function* blocks(text: string, legacyCount = false): Generator<BendUnits> {
  let start = 0;
  while (start < text.length) {
    let end = Math.min(text.length, start + BLOCK);
    if (end < text.length) {
      if (legacyCount) {
        // The legacy counter skips *any* unit after a high surrogate.
        // An odd trailing run therefore owns one unit of the next block.
        let i = end;
        while (i > start && (text.charCodeAt(i - 1) & 0xfc00) === 0xd800) i--;
        end += (end - i) % 2;
      } else if ((text.codePointAt(end - 1) ?? 0) > 0xffff) {
        end++;
      }
    }
    yield unitsOf(text.slice(start, end));
    start = end;
  }
}

export function codepointCount(text: string): number {
  if (text.length <= BLOCK) return kernel.codepoint_count(unitsOf(text));
  let total = 0;
  for (const block of blocks(text, true)) total += kernel.codepoint_count(block);
  return total;
}

export function codepointCompare(a: string, b: string): number {
  if (a.length > BLOCK || b.length > BLOCK) {
    // Drop only complete equal scalars. A shared high surrogate may
    // introduce two different scalars, or be unpaired on just one side.
    let i = 0;
    while (i < a.length && i < b.length) {
      const cp = a.codePointAt(i);
      if (cp === undefined || cp !== b.codePointAt(i)) break;
      i += cp > 0xffff ? 2 : 1;
    }
    if (i === a.length || i === b.length) return a.length - b.length;
    return codepointCompare(a.slice(i, i + 2), b.slice(i, i + 2));
  }
  const delta = kernel.compare_delta(unitsOf(a), unitsOf(b));
  switch (delta.$) {
    case 'Same': return 0;
    case 'Greater': return delta.extra + 1;
    case 'Smaller': return -(delta.extra + 1);
  }
}

export function bucketIndex(title: string, mandarin: boolean): number {
  return kernel.bucket_of_title(unitsOf(title.slice(0, 2)), mandarin);
}

export function filenameForTitle(title: string): string {
  let result = '';
  for (const block of blocks(title)) result += stringOf(kernel.filename_units(block));
  return result;
}

export function isSkippedTitle(title: string): boolean {
  return kernel.is_skipped_title(unitsOf(title));
}

export function isPuaCodePoint(cp: number): boolean {
  if (!Number.isInteger(cp) || cp < 0 || cp > 0x10ffff) return false;
  return kernel.is_pua(cp);
}

export function isUnicodeScalar(cp: number): boolean {
  if (!Number.isInteger(cp) || cp < 0 || cp > 0x10ffff) return false;
  return kernel.is_unicode_scalar(cp);
}

export function classifyHexCodePoint(cp: number): 0 | 1 | 2 {
  if (!Number.isInteger(cp) || cp < 0 || cp > 0x10ffff) return 0;
  const kind = kernel.classify_hex(cp);
  if (kind === 0 || kind === 1 || kind === 2) return kind;
  throw new RangeError(`Unknown Bend classification: ${kind}`);
}

export function findPuaCodePoints(text: string): number[] {
  if (text.length <= BLOCK) return numbersOf(kernel.find_pua(unitsOf(text)));
  const seen = new Set<number>();
  for (const block of blocks(text)) {
    for (const cp of numbersOf(kernel.find_pua(block))) seen.add(cp);
  }
  return [...seen];
}

export function cellTypeToCtype(kind: number): number {
  return kernel.cell_ctype(kind);
}

export function definitionSourceColumn(rowLength: number, source: number): number {
  const column = kernel.definition_source_column(rowLength, source);
  return column === kernel.missing_column() ? -1 : column;
}

export function prefixLen(title: string): number {
  return kernel.prefix_len(unitsOf(title.slice(0, 2)));
}

export function chunkLayout(len: number, parts: number) {
  const workers = Math.max(1, Math.min(len, parts));
  return {
    size: kernel.split_chunk_size(len, workers),
    count: kernel.split_chunk_count(len, workers),
  };
}

export { kernel };
