// Cuts the part of bend/kernel.bend and bend/LAWS.bend that a prover can read.
// Every kept definition and law is copied byte for byte from the production file.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const bend = join(dirname(fileURLToPath(import.meta.url)), '..');

// b2r 0.5.0 cannot confirm the surrogate arithmetic in decode_units, with or
// without --require-core. Its core also stops at the literal 1048576, so the
// upper Unicode bounds need the reader.
// Difference only holds results of the comparison, which needs decode_units.
const decodeLaws = [
  'compare_refl', 'compare_zero_same', 'compare_zero_eq', 'compare_antisym_zero',
  'compare_antisym_lt', 'compare_antisym_gt', 'compare_trans_le', 'compare_delta_antisym',
  'find_pua_all_pua', 'find_pua_unique',
];
const largeLiteralLaws = [
  'classify_exclusive', 'classify_invalid', 'classify_pua', 'classify_resolved', 'is_pua_iff',
];

/** What each tier leaves out. Losing a law that `omittedLaws` does not list is an error. */
export const tiers = {
  core: {
    requireCore: true,
    exclude: ['decode_units', 'Difference', 'is_pua', 'is_pua_range', 'is_unicode_scalar'],
    omittedLaws: [...largeLiteralLaws, ...decodeLaws],
  },
  reader: {
    requireCore: false,
    exclude: ['decode_units', 'Difference'],
    omittedLaws: decodeLaws,
  },
};

/** Splits a file into its header and the top-level blocks that start with `keyword`, a regex source. */
export function blocks(source, keyword) {
  const starts = [...source.matchAll(new RegExp(`^(?:#.*\\n)*(?:${keyword}) ([A-Za-z_]\\w*)`, 'gm'))];
  if (!starts.length) throw new Error(`No ${keyword} blocks found`);
  const items = starts.map((match, index) => ({
    name: match[1],
    text: source.slice(match.index, starts[index + 1]?.index),
  }));
  for (const { name, text } of items) {
    const tops = text.split('\n').filter(line => /^[^\s#]/.test(line));
    if (tops.length !== 1) throw new Error(`Unexpected top-level text in ${keyword} ${name}: ${tops[1]}`);
  }
  if (new Set(items.map(item => item.name)).size !== items.length) throw new Error(`Duplicate ${keyword} name`);
  return { header: source.slice(0, starts[0].index), items };
}

function references(text) {
  return new Set(text.replace(/#.*$/gm, '').match(/[A-Za-z_][\w.]*/g));
}

/**
 * Drops the `exclude` definitions, everything that calls them, and every law
 * about them. `omitted` maps each dropped name to the definition that caused it.
 */
export function extract(exclude) {
  const kernel = blocks(readFileSync(join(bend, 'kernel.bend'), 'utf8'), 'def|type');
  const laws = blocks(readFileSync(join(bend, 'LAWS.bend'), 'utf8'), 'law');
  const omitted = new Map(exclude.map(name => [name, name]));
  for (const name of exclude) {
    if (!kernel.items.some(item => item.name === name)) throw new Error(`kernel.bend has no def ${name}`);
  }
  for (let size = -1; size !== omitted.size;) {
    size = omitted.size;
    for (const { name, text } of kernel.items) {
      const cause = [...references(text)].find(ref => omitted.has(ref));
      if (cause && !omitted.has(name)) omitted.set(name, cause);
    }
  }
  const omittedLaws = new Map();
  for (const { name, text } of laws.items) {
    const cause = [...references(text)].find(ref => ref.startsWith('K.') && omitted.has(ref.slice(2)));
    if (cause) omittedLaws.set(name, cause.slice(2));
  }
  const keep = ({ header, items }, dropped) => {
    const kept = items.filter(item => !dropped.has(item.name));
    return { names: kept.map(item => item.name), text: header + kept.map(item => item.text).join('') };
  };
  return {
    kernel: { ...keep(kernel, omitted), omitted },
    laws: { ...keep(laws, omittedLaws), omitted: omittedLaws },
  };
}

/** Writes the subset as kernel.bend and LAWS.bend in `directory`. */
export function writeSubset(directory, exclude) {
  const subset = extract(exclude);
  mkdirSync(directory, { recursive: true });
  writeFileSync(join(directory, 'kernel.bend'), subset.kernel.text);
  writeFileSync(join(directory, 'LAWS.bend'), subset.laws.text);
  return subset;
}
