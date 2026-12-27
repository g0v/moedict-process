import { describe, expect, it } from 'bun:test';
import book from '../data/gif-semantics.json';
import { locate, verifySemantics } from '../scripts/gif-semantics';

describe('source images and semantic text', () => {
  it('counts every marker in the field and preserves ordinary text and both Yang locations', () => {
    const rows = verifySemantics(book);
    const yang = rows.filter(r => r.title === '宏儒碩學').sort((a, b) => a.position - b.position);
    expect(yang.map(r => r.marker)).toEqual([
      '&f2d9e_.gif;', '&f04fb_.gif;', '&f2fe4_.gif;', '&f2d9e_.gif;',
    ]);
    expect(yang.map(r => r.position)).toEqual([0, 1, 2, 3]);
    const pillow = rows.filter(r => r.title === '安枕');
    expect(pillow).toHaveLength(1);
    expect(pillow[0]?.text).toContain('〈&f2bd4_.gif;上〉詩：「病叟少安枕');
    const generals = book.markers.filter(m => m.text === '將');
    expect(new Set(generals.map(m => m.image)).size).toBe(2);
  });

  it('does not conflate a filename with the text or accept a different image', () => {
    const copy = structuredClone(book);
    const first = copy.markers.find(m => m.marker === '&f1825_.gif;');
    const second = copy.markers.find(m => m.marker === '&f1834_.gif;');
    if (!first || !second) throw new Error('Missing general variant');
    first.image = second.image;
    first.sha256 = second.sha256;
    expect(() => verifySemantics(copy)).toThrow();
  });

  it('rejects drift in reading, position, field, title, language or surrounding text', () => {
    const rows = verifySemantics(book);
    for (const edit of [
      { reading: 'ㄙ' }, { position: 1 }, { field: 'f' }, { title: '釀' },
      { lang: 't' }, { text: '&4364_.gif;' },
    ]) {
      const other = rows.map(r => r.title === '釃' ? { ...r, ...edit } : r);
      expect(() => verifySemantics(book, other)).toThrow();
    }
    expect(() => verifySemantics(book, [...rows, ...rows])).toThrow();
  });

  it('removes only link markup outside a filename when locating a marker', () => {
    const context = { lang: 'a', title: '安枕', reading: 'ㄢ ㄓㄣˇ', field: 'q' };
    const rows = locate({ ...context, text: '〈&f2bd4_.gif;上〉`安枕~' });
    expect(rows[0]?.text).toBe('〈&f2bd4_.gif;上〉安枕');
    expect(() => locate({ ...context, text: '〈&f2`bd4~_.gif;上〉' })).toThrow();
    expect(locate({ ...context, text: '病叟少安枕' })).toEqual([]);
  });
});
