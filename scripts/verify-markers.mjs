#!/usr/bin/env bun
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const source = 'https://dict.variants.moe.edu.tw/dictView.jsp?ID=73607&la=0';
const citation = '《集韻．平聲．支韻》：「釃，以水&4364_.gif;糟。」';
const approved = { lang: 'a', title: '釃', field: 'q' };
const markerPattern = /&[0-9a-f]+_\.gif;/g;
const book = 'bend/markers';
const json = file => JSON.parse(readFileSync(file, 'utf8'));

function run(command, ...args) {
  const result = spawnSync(command, args, { stdio: 'inherit' });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(`${command} failed: ${result.status ?? result.signal}`);
}

function reviewed({ lang, title, field }, reading, text) {
  return lang === 'a' && title === '釃' && field === 'q' && reading === 'ㄌㄧˊ' && text === citation;
}

function checkInventory(lookup) {
  const bytes = readFileSync('data/gif-markers.json', 'utf8');
  const { markers } = JSON.parse(bytes);
  const occurrences = [];
  const expected = markers.map(({ marker, occurrences: rows }) => {
    assert.match(marker, /^&[0-9a-f]+_\.gif;$/);
    assert(rows.length > 0);
    for (const { lang, title, field } of rows) {
      assert(lang === 'a' && title && (field === 'q' || field === 'f'));
      occurrences.push({ marker, lang, title, field });
    }
    const cp = lookup(marker, true);
    assert.equal(lookup(marker, false), 0);
    if (!cp) return { marker, status: 'unresolved', occurrences: rows };
    assert.deepEqual(rows, [approved]);
    assert.equal(String.fromCodePoint(cp), '䍤');
    return { marker, status: 'verified', occurrences: rows, glyph: '䍤', source };
  });
  assert.equal(bytes, JSON.stringify({ version: 1, markers: expected }, null, 2) + '\n');
  assert.equal(new Set(markers.map(m => m.marker)).size, 19);
  assert.equal(markers.length, 19);
  assert.equal(expected.filter(m => m.status === 'verified').length, 1);
  assert.equal(occurrences.length, 21);
  assert.deepEqual(occurrences.filter(x => x.field === 'f').map(x => x.title).sort(),
    ['衝犯', '瘜肉', '撥蠟法', '咳唾成珠'].sort());
  assert.equal(occurrences.filter(x => x.marker === '&f2d9e_.gif;' && x.title === '宏儒碩學').length, 2);
  console.log('Inventory: 19 markers, 21 occurrences (17 q, 4 f), 1 verified');
  return occurrences;
}

function checkCorpus(root, occurrences, lookup) {
  const actual = [];
  let hits = 0;
  const plain = s => s.replace(/[`~]/g, '');
  for (const [lang, folder] of Object.entries({ a: 'pack', t: 'ptck', h: 'phck', c: 'pcck' })) {
    const dir = join(root, folder);
    const files = readdirSync(dir).filter(name => name.endsWith('.txt'));
    assert(files.length > 0, `empty ${dir}`);
    for (const name of files) {
      const raw = readFileSync(join(dir, name), 'utf8');
      if (!raw.includes('_.gif;')) continue;
      const before = actual.length;
      for (const entry of Object.values(JSON.parse(raw))) {
        for (const h of entry.h ?? []) {
          for (const d of h.d ?? []) {
            for (const field of ['q', 'f']) {
              for (const value of [d[field] ?? []].flat()) {
                const text = plain(value);
                for (const [marker] of text.matchAll(markerPattern)) {
                  const row = { marker, lang, title: plain(entry.t), field };
                  const cp = lookup(marker, reviewed(row, h.b, text));
                  if (cp) hits++;
                  assert.equal(cp, marker === '&4364_.gif;' ? 0x4364 : 0, JSON.stringify(row));
                  actual.push(row);
                }
              }
            }
          }
        }
      }
      assert.equal(actual.length - before, raw.split('_.gif;').length - 1, `unaccounted marker in ${name}`);
    }
  }
  const keys = rows => rows.map(row => JSON.stringify(row)).sort();
  assert.deepEqual(keys(actual), keys(occurrences));
  assert.equal(hits, 1);
  console.log('Corpus: all occurrences matched, only 釃 ㄌㄧˊ q → 䍤');
}

const tmp = mkdtempSync(join(tmpdir(), 'moedict-markers-'));
try {
  run('bend', `${book}/PROOF.bend`, '--verdict');
  const js = join(tmp, 'kernel.mjs');
  run('bend', `${book}/kernel.bend`, '-o', js);
  const { marker_lookup: lookup } = (await import(pathToFileURL(js).href)).default;
  const rows = checkInventory(lookup);
  assert(reviewed(approved, 'ㄌㄧˊ', citation));
  assert(!reviewed(approved, 'ㄙ', citation));
  assert(!reviewed({ ...approved, field: 'f' }, 'ㄌㄧˊ', citation));
  assert(!reviewed({ ...approved, title: '釀' }, 'ㄌㄧˊ', citation));
  assert(!reviewed({ ...approved, lang: 't' }, 'ㄌㄧˊ', citation));
  assert(!reviewed(approved, 'ㄌㄧˊ', '&4364_.gif;'));
  if (process.argv[2]) checkCorpus(process.argv[2], rows, lookup);

  const path = join(tmp, 'receipt.json');
  run('b2r', 'verify', `${book}/kernel.bend`, '--proof', 'antt', '--require-core',
    '--mutations', `${book}/mutants`, '--receipt', path);
  const receipt = json(path);
  assert.equal(receipt.version, '0.5.0');
  assert.equal(receipt.status, 'passed');
  assert(receipt.requireCore);
  assert.equal(receipt.antt.trust.holes, 0);
  assert.deepEqual(receipt.antt.trust.axioms, []);
  const { mutations } = json(`${book}/mutants/mutations.json`);
  assert.equal(mutations.length, 3);
  for (const { name, expect } of mutations) {
    const result = receipt.mutations.results.find(r => r.name === name);
    assert(result?.refuted.some(r => r.name === expect.law && r.status === 'refuted'), name);
    console.log(`refuted ${expect.law}: ${name}`);
  }
  if (process.env.BEND_RECEIPTS_DIR) {
    mkdirSync(process.env.BEND_RECEIPTS_DIR, { recursive: true });
    copyFileSync(path, join(process.env.BEND_RECEIPTS_DIR, 'assurance-markers.json'));
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
