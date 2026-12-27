#!/usr/bin/env bun
// Proves the laws in bend/LAWS.bend about bend/kernel.bend with b2r and AnTT.
// b2r reads part of the kernel, so each tier in bend/assurance/extract.mjs is
// verified on a mechanical cut in a temp directory. Set BEND_RECEIPTS_DIR to
// save the receipts as assurance-<tier>.json.
import { spawn } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { tiers, writeSubset } from '../bend/assurance/extract.mjs';

const assurance = join(dirname(fileURLToPath(import.meta.url)), '../bend/assurance');

function b2r(args) {
  return new Promise((resolve, reject) => {
    const child = spawn('b2r', args, { stdio: ['ignore', 'ignore', 'pipe'] });
    let stderr = '';
    child.stderr.setEncoding('utf8').on('data', chunk => { stderr += chunk; });
    child.on('error', reject);
    child.on('close', status => resolve({ status, stderr }));
  });
}

function checkReceipt(receipt, laws, planned, requireCore) {
  if (receipt.status !== 'passed') throw new Error(`receipt status is ${receipt.status}`);
  const covered = new Set(receipt.coverage.map(row => row.law));
  const unproved = laws.filter(law =>
    !covered.has(law) || receipt.antt.laws.find(row => row.name === law)?.status !== 'proved');
  if (unproved.length) throw new Error(`not proved: ${unproved.join(', ')}`);
  const { axioms, holes } = receipt.antt.trust;
  if (axioms.length || holes) throw new Error(`proofs rest on ${axioms.length} axioms and ${holes} holes`);
  const readers = [receipt.readBack.checkedBy, receipt.readBack.lawsCheckedBy]
    .flatMap(Object.entries).filter(([, by]) => by !== 'core').map(([name]) => name);
  if (requireCore && (!receipt.requireCore || readers.length)) {
    throw new Error(`not confirmed by the core: ${readers.join(', ')}`);
  }
  for (const { name, expect } of planned) {
    const result = receipt.mutations.results.find(row => row.name === name);
    if (result?.refuted.find(row => row.name === expect.law)?.status !== 'refuted') {
      throw new Error(`mutant "${name}" did not refute ${expect.law}`);
    }
  }
  return readers;
}

async function verify(tier, { requireCore, exclude, omittedLaws }, out) {
  const directory = join(out, tier);
  const { kernel, laws } = writeSubset(directory, exclude);
  const lost = [...laws.omitted].filter(([law]) => !omittedLaws.includes(law));
  if (lost.length) {
    throw new Error(`laws no longer covered: ${lost.map(([law, cause]) => `${law} (needs ${cause})`).join(', ')}`);
  }
  const mutants = join(assurance, 'mutants', tier);
  const receiptPath = join(directory, 'receipt.json');
  const { status, stderr } = await b2r([
    'verify', join(directory, 'kernel.bend'), '--proof', 'antt',
    ...(requireCore ? ['--require-core'] : []),
    '--clients', join(assurance, 'proofs'),
    '--mutations', mutants,
    '--receipt', receiptPath,
  ]);
  if (status !== 0) throw new Error(`b2r verify exited ${status}\n${stderr}`);
  const receipt = JSON.parse(readFileSync(receiptPath, 'utf8'));
  const { mutations } = JSON.parse(readFileSync(join(mutants, 'mutations.json'), 'utf8'));
  const readers = checkReceipt(receipt, laws.names, mutations, requireCore);
  return [
    `${tier}: AnTT proved ${laws.names.length} laws about ${kernel.names.length} production definitions`
      + ` (require-core=${requireCore}, confirmed by reader=${readers.length})`,
    ...mutations.map(({ name, expect }) => `  refuted  ${expect.law}: ${name}`),
    `  left out definitions: ${[...kernel.omitted.keys()].join(', ')}`,
    `  left out laws: ${[...laws.omitted.keys()].join(', ')}`,
  ].join('\n');
}

const receipts = process.env.BEND_RECEIPTS_DIR;
const saved = tier => join(receipts, `assurance-${tier}.json`);
if (receipts) {
  mkdirSync(receipts, { recursive: true });
  // An old receipt must not outlive a failed run.
  for (const tier of Object.keys(tiers)) rmSync(saved(tier), { force: true });
}

const out = mkdtempSync(join(tmpdir(), 'moedict-assurance-'));
try {
  const names = Object.keys(tiers);
  const results = await Promise.allSettled(names.map(tier => verify(tier, tiers[tier], out)));
  for (const [index, { status, value, reason }] of results.entries()) {
    const tier = names[index];
    if (status === 'rejected') {
      console.error(`${tier}: ${reason.message}`);
      process.exitCode = 1;
      continue;
    }
    console.log(value);
    if (receipts) copyFileSync(join(out, tier, 'receipt.json'), saved(tier));
  }
} finally {
  rmSync(out, { recursive: true, force: true });
}
