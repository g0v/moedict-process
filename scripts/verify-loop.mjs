#!/usr/bin/env bun
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

const sources = [
  'bend/*.bend', 'bend/cases.json', 'bend/assurance/**/*',
  'bend/markers/**/*', 'data/gif-*.json', 'scripts/verify-markers.mjs', 'scripts/gif-semantics.ts',
  'bend/lean/*.lean', 'bend/lean/lake*', 'bend/lean/lean-toolchain',
  'src/bend/*', 'scripts/{verify-bend,assurance,lean}.mjs',
];

function snapshot() {
  return sources.flatMap(pattern => [...new Bun.Glob(pattern).scanSync({ onlyFiles: true })])
    .sort().map(file => `${file}\0${readFileSync(file, 'utf8')}`).join('\0');
}

let previous;
function check() {
  const current = snapshot();
  if (current === previous) return;
  previous = current;
  const result = spawnSync('bun', ['run', 'verify'], { stdio: 'inherit' });
  if (result.error) throw result.error;
  process.exitCode = result.status ?? 1;
}

check();
if (process.argv.includes('--watch')) setInterval(check, 500);
