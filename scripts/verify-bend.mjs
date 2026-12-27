#!/usr/bin/env bun
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { spawnSync } from 'node:child_process';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { deepStrictEqual } from 'node:assert';
import kernel from '../src/bend/kernel.mjs';
import cases from '../bend/cases.json';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');

function run(command, args, expectedVersion) {
  const result = spawnSync(command, args, {
    cwd: root, stdio: ['ignore', expectedVersion ? 'pipe' : 'inherit', 'inherit'],
  });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(`${command} failed: ${result.signal ?? result.status}`);
  if (expectedVersion) {
    const version = result.stdout.toString().trim();
    if (version !== expectedVersion) throw new Error(`Expected ${expectedVersion}, got ${version}`);
    console.log(`${command}: ${version}`);
  }
}

run('bend', ['version'], 'bend 2.0.41');
run('bend', ['bend/PROOF.bend', '--verdict']);

const scratch = mkdtempSync(join(tmpdir(), 'moedict-compile-'));
try {
  const output = join(scratch, 'kernel.mjs');
  run('bend', ['bend/kernel.bend', '-o', output]);
  if (!readFileSync(output).equals(readFileSync(join(root, 'src/bend/kernel.mjs')))) {
    throw new Error('Stale src/bend/kernel.mjs; run bun run bend:compile');
  }
} finally {
  rmSync(scratch, { recursive: true, force: true });
}

for (const { fn, args, expected } of cases) {
  deepStrictEqual(kernel[fn](...args), expected, `${fn}(${args.join(', ')})`);
}
console.log(`Bend JS matches source; ${cases.length} ABI cases passed`);

if (!process.argv.includes('--bend-only')) {
  run('b2r', ['--version'], '0.5.0');
  run('bun', ['scripts/verify-markers.mjs']);
  run('bun', ['scripts/gif-semantics.ts']);
  run('bun', ['scripts/assurance.mjs']);
  run('bun', ['scripts/lean.mjs']);
}
