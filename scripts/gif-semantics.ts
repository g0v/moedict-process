import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import inventory from '../data/gif-markers.json';
import research from '../data/gif-marker-review.json';
import semantics from '../data/gif-semantics.json';

type Sidecar = typeof semantics;
type Row = Sidecar['markers'][number];
type Anchor = Row['occurrences'][number];
type Located = Anchor & { marker: string };
const token = /&[^&;\s"<>]+\.gif;/gi;
const plain = (s: string) => s.replace(/[`~]/g, '');
const hash = (bytes: Buffer) => createHash('sha256').update(bytes).digest('hex');

// Position is among all GIFs in this field, not among matches of one filename.
export function locate(context: Omit<Anchor, 'position'>): Located[] {
  const text = plain(context.text);
  const markers = context.text.match(token) ?? [];
  assert.deepEqual(markers, text.match(token) ?? [], 'Link markup splits a marker');
  return markers.map((marker, position) => ({ marker, ...context, text, position }));
}

function compareAnchors(actual: Located[], expected: Located[]) {
  const keys = (rows: Located[]) => rows.map(({ marker, lang, title, reading, field, text, position }) =>
    JSON.stringify([marker, lang, title, reading, field, text, position])).sort();
  const expectedKeys = keys(expected);
  assert.equal(new Set(expectedKeys).size, expectedKeys.length, 'Duplicate anchor');
  assert.deepEqual(keys(actual), expectedKeys, 'Occurrence context or position changed');
}

export function verifySemantics(book: Sidecar, corpus?: Located[]) {
  assert.equal(book.version, 1);
  assert.equal(book.markers.length, inventory.markers.length);
  const expected: Located[] = [];
  const fields = new Map<string, Omit<Anchor, 'position'>>();
  for (const [index, item] of inventory.markers.entries()) {
    const row = book.markers[index];
    assert(row && row.marker === item.marker, `Missing or reordered marker ${item.marker}`);
    const study = research.markers.find(entry => entry.marker === item.marker);
    const stem = item.marker.slice(1, -6);
    // 荷葉浦中 is 葉, not 䈎. 彝 and the Ministry's headword 彞 share A01266.
    const ids = study ? (study.variants ?? [])
      .filter(v => v.head === row.text || (v.head === '彞' && row.text === '彝'))
      .map(v => v.id) : ['C10518'];
    assert.equal(row.text, study?.reading ?? item.glyph);
    assert.deepEqual(row.variantIds, ids);
    assert.equal(row.source, `https://dict.revised.moe.edu.tw/char/${stem}_.gif`);
    const bytes = Buffer.from(row.image.slice('data:image/gif;base64,'.length), 'base64');
    assert.equal(row.image, `data:image/gif;base64,${bytes.toString('base64')}`);
    assert.match(bytes.toString('ascii', 0, 6), /^GIF8[79]a$/);
    assert.equal(bytes.readUInt16LE(6), 20);
    assert.equal(bytes.readUInt16LE(8), 20);
    assert.equal(hash(bytes), row.sha256);
    assert.equal(row.sha256, study?.gifSha256 ??
      '6f28ceffe832bd44c95a762c91f8562fd8e38f268beae2c1347afea37307c501');
    assert.deepEqual(row.occurrences.map(({ lang, title, field }) => ({ lang, title, field })), item.occurrences);
    for (const [j, anchor] of row.occurrences.entries()) {
      const { lang, title, reading, field, text } = anchor;
      assert(reading.trim() && text === plain(text), `Invalid anchor for ${row.marker}`);
      if (study) {
        const occurrence = study.occurrences[j];
        assert(occurrence && text.includes(occurrence.excerpt), `Missing excerpt for ${row.marker}`);
      } else {
        assert.equal(row.marker, '&4364_.gif;');
        assert.equal(reading, 'ㄌㄧˊ');
        assert.equal(text, '《集韻．平聲．支韻》：「釃，以水&4364_.gif;糟。」');
      }
      fields.set(JSON.stringify([lang, title, reading, field, text]), { lang, title, reading, field, text });
      expected.push({ marker: row.marker, ...anchor });
    }
  }
  compareAnchors([...fields.values()].flatMap(locate), expected);
  if (corpus) compareAnchors(corpus, expected);
  return expected;
}

type Entry = {
  t: string;
  h?: { b: string; d?: { f?: string; q?: string[] }[] }[];
};

export function scanCorpus(root: string) {
  const rows: Located[] = [];
  for (const [lang, folder] of Object.entries({ a: 'pack', t: 'ptck', h: 'phck', c: 'pcck' })) {
    const dir = join(root, folder);
    const files = readdirSync(dir).filter(name => name.endsWith('.txt'));
    assert(files.length, `Empty pack directory: ${dir}`);
    for (const name of files) {
      const raw = readFileSync(join(dir, name), 'utf8');
      const count = raw.match(/\.gif;/gi)?.length ?? 0;
      if (!count) continue;
      const before = rows.length;
      const entries: Record<string, Entry> = JSON.parse(raw);
      for (const entry of Object.values(entries)) {
        for (const h of entry.h ?? []) {
          for (const d of h.d ?? []) {
            for (const field of ['f', 'q'] as const) {
              for (const text of [d[field] ?? []].flat()) {
                rows.push(...locate({ lang, title: plain(entry.t), reading: h.b, field, text }));
              }
            }
          }
        }
      }
      assert.equal(rows.length - before, count, `Unaccounted marker in ${lang}/${name}`);
    }
  }
  return rows;
}

if (import.meta.main) {
  const root = process.argv[2];
  const rows = verifySemantics(semantics, root ? scanCorpus(root) : undefined);
  console.log(`${semantics.markers.length} original GIFs, ${rows.length} exact anchors (${root ? 'four packs' : 'offline'})`);
}
