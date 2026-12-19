#!/usr/bin/env node
/**
 * Consume Pallet Runner unlock drops into a fresh Shinobi state and print one JSON summary line (Task 5).
 * Usage: node tools/consume-unlocks.mjs [--dir PATH]   (default: ../pallet-runner/out/unlocks)
 * Exit 0 even when files are skipped; skipped files are listed with their errors.
 */
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
if (args.includes('--help') || args.includes('-h')) {
  process.stdout.write('Usage: node tools/consume-unlocks.mjs [--dir PATH]\n');
  process.exit(0);
}
const dirIdx = args.indexOf('--dir');
const dir = dirIdx >= 0 ? resolve(args[dirIdx + 1]) : resolve(root, '../pallet-runner/out/unlocks');

const { consumeUnlockDir } = await import(pathToFileURL(join(root, 'src/core/unlock-reader-node.js')).href);
const { applied, skipped, state } = consumeUnlockDir(dir);
process.stdout.write(JSON.stringify({ applied, skipped, state }) + '\n');
