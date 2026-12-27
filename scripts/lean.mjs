#!/usr/bin/env bun
// Proves bend/lean/PackPartition.lean with Mathlib about code cut from bend/kernel.bend.
// Needs b2r 0.5.0 and Lean and Lake 4.37.1 on PATH. The first run downloads
// Mathlib into bend/lean/.lake, which CI can cache.
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { blocks } from '../bend/assurance/extract.mjs';

const bend = join(dirname(fileURLToPath(import.meta.url)), '../bend');
const project = join(bend, 'lean');
const generated = join(project, 'generated');
const MATHLIB_MODULE = 'Mathlib.Algebra.BigOperators.Group.Finset.Basic';
const ALLOWED_AXIOMS = new Set(['propext', 'Classical.choice', 'Quot.sound']);

function run(command, args, { capture = false } = {}) {
  const result = spawnSync(command, args, {
    cwd: project,
    encoding: 'utf8',
    stdio: ['ignore', capture ? 'pipe' : 'inherit', 'inherit'],
    env: {
      MATHLIB_CACHE_DIR: join(project, '.lake/mathlib-cache'),
      MATHLIB_NO_CACHE_ON_UPDATE: '1',
      ...process.env,
    },
  });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    if (capture) console.error(result.stdout);
    throw new Error(`${command} ${args.join(' ')} exited with ${result.status ?? result.signal}`);
  }
  return result.stdout;
}

function sourceBlocks(file, keyword) {
  const { header, items } = blocks(readFileSync(join(bend, file), 'utf8'), keyword);
  return { header, items: new Map(items.map(({ name, text }) => [name, text])) };
}

const words = text => text.match(/\w+/g);

/** Copies the laws and definitions `theorems` names, and all they call, byte for byte. */
function extract(theorems) {
  const kernel = sourceBlocks('kernel.bend', 'def|type');
  const laws = sourceBlocks('LAWS.bend', 'law');
  const named = new Set(words(theorems));
  const keptLaws = [...laws.items].filter(([name]) => named.has(`law_${name}`));
  const keptDefs = new Set();
  const visit = text => {
    for (const word of words(text)) {
      if (keptDefs.has(word) || !kernel.items.has(word)) continue;
      keptDefs.add(word);
      visit(kernel.items.get(word));
    }
  };
  if (!keptLaws.length) throw new Error('Mathlib client does not use any production law');
  visit(theorems);
  for (const [, text] of keptLaws) visit(text);
  const defs = [...kernel.items].filter(([name]) => keptDefs.has(name));

  const markerKernel = sourceBlocks('markers/kernel.bend', 'def');
  const markerLaws = sourceBlocks('markers/LAWS.bend', 'law');
  const imports = ({ header }) => header.replace(/^#.*$/gm, '').trim();
  if (imports(markerKernel) !== imports(kernel) || imports(markerLaws) !== imports(laws)) {
    throw new Error('Marker and pack imports differ');
  }
  defs.push(...markerKernel.items);
  keptLaws.push(...markerLaws.items);

  rmSync(generated, { recursive: true, force: true });
  mkdirSync(generated, { recursive: true });
  const write = (file, { header }, items) =>
    writeFileSync(join(generated, file), header + items.map(([, text]) => text).join(''));
  write('kernel.bend', kernel, defs);
  write('LAWS.bend', laws, keptLaws);
  console.log(`definitions: ${defs.map(([name]) => name).join(', ')}`);
  console.log(`laws: ${keptLaws.map(([name]) => name).join(', ')}`);
  return keptLaws.length;
}

/** Fails unless Lean reports only allowed axioms for every theorem in the file. */
function auditAxioms(theorems) {
  const messages = run('lake', ['env', 'lean', '--json', 'PackPartition.lean'], { capture: true })
    .trim()
    .split('\n')
    .map(line => JSON.parse(line));
  const problem = messages.find(message => message.severity !== 'information');
  if (problem) throw new Error(`Lean ${problem.severity} at line ${problem.pos.line}: ${problem.data}`);
  for (const [, name] of theorems.matchAll(/^theorem (\S+)/gm)) {
    const report = messages.find(({ data }) => data.startsWith(`'${name}' `))?.data;
    const list = report?.match(/depends on axioms: \[([^\]]*)\]/)?.[1];
    if (list === undefined && !report?.endsWith('does not depend on any axioms')) {
      throw new Error(`No axiom report for ${name}`);
    }
    const axioms = list?.split(',').map(axiom => axiom.trim()) ?? [];
    const extra = axioms.filter(axiom => !ALLOWED_AXIOMS.has(axiom));
    if (extra.length) throw new Error(`${name} depends on ${extra.join(', ')}`);
    console.log(`${name}: ${axioms.join(', ') || 'no axioms'}`);
  }
}

const theorems = readFileSync(join(project, 'PackPartition.lean'), 'utf8');
const lawCount = extract(theorems);
const receipt = JSON.parse(
  run(
    'b2r',
    ['lean', '--kernel', 'generated/kernel.bend', '--laws', 'generated/LAWS.bend', '--out', 'generated/b2r', '--json'],
    { capture: true },
  ),
);
if (receipt.check.checkedLaws !== lawCount) {
  throw new Error(`Lean checked ${receipt.check.checkedLaws} of ${lawCount} laws`);
}

const olean = `.lake/packages/mathlib/.lake/build/lib/lean/${MATHLIB_MODULE.replaceAll('.', '/')}.olean`;
if (!existsSync(join(project, olean))) run('lake', ['exe', 'cache', 'get', MATHLIB_MODULE]);
run('lake', ['build']);
auditAxioms(theorems);

const { markers } = JSON.parse(readFileSync(join(bend, '../data/gif-markers.json'), 'utf8'));
const tokens = markers.flatMap(({ marker, occurrences }) => {
  if (!/^&[0-9a-f]+_\.gif;$/.test(marker)) throw new Error(`Invalid marker ${marker}`);
  return occurrences.map(() => marker);
});
const inventory = `import PackPartition
def inventory : List String := ${JSON.stringify(tokens)}
example : inventory.length = 21 := by decide
example : (inventory.map fun s => markerHit (asText s) true).sum = 1 := by decide
example : (inventory.map fun s => markerHit (asText s) false).sum = 0 := by decide
`;
writeFileSync(join(generated, 'Inventory.lean'), inventory);
run('lake', ['env', 'lean', 'generated/Inventory.lean']);
console.log('Lean: 21 occurrences; one candidate, zero hits outside the citation');
