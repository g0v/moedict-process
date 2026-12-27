import { describe, expect, it, beforeEach, afterEach } from 'bun:test';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { tmpdir } from 'node:os';
import {
  appendTwblgEmptyReadings,
  buildCategoryFiles,
  buildSpecialPacks,
  buildTwblgIndex,
} from '~/pack/special';
import type { GrokEntry } from '~/pack/types';

// Legacy fixture a/ specials still embed plane-15 PUA; happy-path tests use
// synthetic PUA-free inputs. Rejection is covered by tests/pack/pua-gate.test.ts.

describe('buildSpecialPacks', () => {
  let out: string;
  beforeEach(() => {
    out = fs.mkdtempSync(path.join(tmpdir(), 'special-'));
  });
  afterEach(() => {
    fs.rmSync(out, { recursive: true, force: true });
  });

  it('builds @.txt with literal "@" and escaped radical keys', () => {
    const aDst = path.join(out, 'a');
    fs.mkdirSync(aDst, { recursive: true });
    fs.writeFileSync(path.join(aDst, '@.json'), JSON.stringify([['一', '丨']]));
    fs.writeFileSync(path.join(aDst, '@一.json'), JSON.stringify(['丁', '七']));
    buildSpecialPacks('a', out);
    const body = fs.readFileSync(path.join(out, 'pack', '@.txt'), 'utf8');
    expect(body.startsWith('{"@":')).toBe(true);
    expect(body).toContain('"@%u4E00":');
    expect(body).not.toMatch(/^\{\n/);
  });

  it('builds =.txt with escaped equals keys', () => {
    const aDst = path.join(out, 'a');
    fs.mkdirSync(aDst, { recursive: true });
    fs.writeFileSync(path.join(aDst, '=地名.json'), JSON.stringify(['臺北', '高雄']));
    buildSpecialPacks('a', out);
    const body = fs.readFileSync(path.join(out, 'pack', '=.txt'), 'utf8');
    expect(body.startsWith('{"%3D%u5730%u540D":')).toBe(true);
    expect(body).not.toMatch(/^\{,/);
    expect(body).not.toMatch(/^\{\n/);
  });

  it('includes @.json as literal "@" key', () => {
    const aDst = path.join(out, 'a');
    fs.mkdirSync(aDst, { recursive: true });
    fs.writeFileSync(path.join(aDst, '@.json'), JSON.stringify([['甲']]));
    buildSpecialPacks('a', out);
    const body = fs.readFileSync(path.join(out, 'pack', '@.txt'), 'utf8');
    expect(body.startsWith('{"@":')).toBe(true);
  });

  it('skips =.json when building =.txt', () => {
    const aDst = path.join(out, 'a');
    fs.mkdirSync(aDst, { recursive: true });
    // =.json would be first in sort; if comma logic were wrong we'd emit "{,".
    fs.writeFileSync(path.join(aDst, '=.json'), JSON.stringify(['成語']));
    fs.writeFileSync(path.join(aDst, '=地名.json'), JSON.stringify(['臺北']));
    buildSpecialPacks('a', out);
    const body = fs.readFileSync(path.join(out, 'pack', '=.txt'), 'utf8');
    expect(body.startsWith('{"%3D%u5730%u540D":')).toBe(true);
    expect(body).toContain('"%3D%u5730%u540D":');
    expect(body).not.toContain('"成語"');
  });
});

describe('Taiwanese source CSV', () => {
  let root: string;
  let csv: string;
  beforeEach(() => {
    root = fs.mkdtempSync(path.join(tmpdir(), 'twblg-csv-'));
    csv = path.join(root, '詞目總檔.csv');
  });
  afterEach(() => {
    fs.rmSync(root, { recursive: true, force: true });
  });

  it('indexes titles with quoted commas, doubled quotes, and astral characters', async () => {
    fs.writeFileSync(
      csv,
      [
        '主編碼,屬性,詞目,音讀,文白屬性,部首',
        '1,1,"一時,一時",tsi̍t-sî,,一',
        '2,"25","講""話""",kóng-uē,,言',
        '3,5, 𪜶 ,in,,人',
        '4,3,略過,,,',
        '5,1',
        '6,2,"未完,A',
        '',
      ].join('\r\n'),
    );
    const output = path.join(root, 't', 'index.json');
    await buildTwblgIndex(csv, output);
    expect(JSON.parse(fs.readFileSync(output, 'utf8'))).toEqual(
      ['一時,一時', '講"話"', '𪜶', '未完,A'].sort(),
    );
  });

  it('keeps column positions when a quoted field precedes the reading label', () => {
    fs.writeFileSync(csv, '1,2,蛇,"siâ, tsuâ",1,虫\n2,2,蛇,sô,,\n');
    const entries: GrokEntry[] = [{ t: '蛇', h: [] }];
    appendTwblgEmptyReadings(entries, csv);
    expect(entries[0]!.h).toEqual([
      { T: 'siâ, tsuâ'.normalize('NFD'), d: [], reading: '文' },
      { T: 'sô'.normalize('NFD'), d: [] },
    ]);
  });
});

describe('buildCategoryFiles', () => {
  it('writes =name files with JSON arrays', () => {
    const out = fs.mkdtempSync(path.join(tmpdir(), 'cat-'));
    try {
      buildCategoryFiles([{ name: '測試', entries: ['甲', '乙'] }], out);
      const content = fs.readFileSync(path.join(out, '=測試'), 'utf8');
      expect(JSON.parse(content)).toEqual(['甲', '乙']);
    } finally {
      fs.rmSync(out, { recursive: true, force: true });
    }
  });
});
