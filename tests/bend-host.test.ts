import { describe, expect, it } from 'bun:test';
import {
  bucketIndex,
  classifyHexCodePoint,
  codepointCompare,
  codepointCount,
  definitionSourceColumn,
  filenameForTitle,
  findPuaCodePoints,
  firstCharCodeUnit,
  isSkippedTitle,
  kernel,
  listOfNumbers,
  prefixLen,
  unitsOf,
} from '../src/bend/host';
import { splitChunks } from '../src/pack/pipeline';

describe('Bend host UTF-16 ABI', () => {
  it('keeps pack bucket identity for BMP, pairs, and unpaired surrogates', () => {
    expect(firstCharCodeUnit('中')).toBe(0x4e2d);
    expect(firstCharCodeUnit('𠀀')).toBe('𠀀'.charCodeAt(1) - 0xdc00);
    expect(firstCharCodeUnit('\uD800')).toBe(0xd800);
    expect(bucketIndex('中', true)).toBe(0x4e2d % 1024);
    expect(bucketIndex('中', false)).toBe(0x4e2d % 128);
  });

  it('counts high-surrogate pairs as one codepoint', () => {
    expect(codepointCount('abc')).toBe(3);
    expect(codepointCount('𠀀')).toBe(1);
    expect(codepointCount('a𠀀b')).toBe(3);
  });

  it('orders by Unicode codepoint, not UTF-16 units', () => {
    expect(codepointCompare('b', 'a')).toBeGreaterThan(0);
    expect(codepointCompare('\uFA3E', '\u{2000D}')).toBeLessThan(0);
    expect(codepointCompare('中', '中')).toBe(0);
  });

  it('strips filename ticks and skips IDS, tokens, and tag sequences', () => {
    expect(filenameForTitle('`中~')).toBe('中');
    expect(isSkippedTitle('⿰木木')).toBe(true);
    expect(isSkippedTitle('{[4e2d]}')).toBe(true);
    expect(isSkippedTitle('\uDB40\uDD00')).toBe(true);
    expect(isSkippedTitle('正常')).toBe(false);
  });

  it('classifies PUA exclusively and collects first-seen PUA', () => {
    expect(classifyHexCodePoint(0xe000)).toBe(1);
    expect(classifyHexCodePoint(0x4e2d)).toBe(2);
    expect(classifyHexCodePoint(0xd800)).toBe(0);
    expect(findPuaCodePoints('a\uE000b\uE000\u{F0000}')).toEqual([0xe000, 0xf0000]);
  });

  it('routes modern definition columns and prefix widths', () => {
    expect(definitionSourceColumn(18, 0)).toBe(15);
    expect(definitionSourceColumn(18, 1)).toBe(-1);
    expect(definitionSourceColumn(14, 0)).toBe(10);
    expect(prefixLen('𠀀木')).toBe(2);
    expect(prefixLen('中文')).toBe(1);
    expect(definitionSourceColumn(2 ** 32, 0)).toBe(15);
  });

  it('partitions in order even when the requested worker count exceeds uint32', () => {
    const items = Array.from({ length: 10 }, (_, i) => i);
    expect(splitChunks(items, 3)).toEqual([[0, 1, 2, 3], [4, 5, 6, 7], [8, 9]]);
    expect(splitChunks(items, 2 ** 32)).toEqual(items.map(i => [i]));
    expect(splitChunks([], 3)).toEqual([]);
    expect(() => splitChunks(items, 0)).toThrow(RangeError);
  });

  it('keeps first-seen PUA across block boundaries in a serialized index', () => {
    const text = '中'.repeat(511) + '\u{F0000}' + '文'.repeat(100_000) + '\uE000\u{F0000}';
    expect(findPuaCodePoints(text)).toEqual([0xf0000, 0xe000]);
  });

  it('counts consecutive high surrogates with the legacy two-unit stride', () => {
    expect(codepointCount('\ud800'.repeat(100_000) + 'a')).toBe(50_001);
    expect(codepointCount('a'.repeat(511) + '\ud800b')).toBe(512);
    expect(codepointCount('a'.repeat(510) + '\ud800\ud800b')).toBe(512);
  });

  it('strips ticks without losing data in long filenames', () => {
    const title = '中𠀀'.repeat(35_000);
    expect(filenameForTitle('`' + title + '~')).toBe(title);
  });

  it('lifts modern-column and bucket laws over collections', () => {
    expect(kernel.modern_rows_never_select_16(listOfNumbers([14, 17, 18, 20]))).toBe(true);
    expect(kernel.filename_units_clean(unitsOf('`中~`'))).toBe(true);
    expect(kernel.classify_exclusive(0xe000)).toBe(true);
    expect(kernel.classify_exclusive(0x4e2d)).toBe(true);
    expect(kernel.classify_exclusive(0xd800)).toBe(true);
  });
});
