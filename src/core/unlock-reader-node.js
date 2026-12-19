/**
 * Node filesystem adapter for unlock-reader.js, kept separate so the core module has no `node:` imports.
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { emptyUnlockState, loadUnlocks, applyUnlocks } from './unlock-reader.js';

export const nodeUnlockFs = {
  readdir: (dir) => readdirSync(dir),
  readFile: (path) => readFileSync(path, 'utf8'),
  size: (path) => statSync(path).size,
};

/**
 * Load and apply every unlock drop under `dir`.
 * Returns { applied: key[], skipped: { file, errors }[], state }.
 */
export function consumeUnlockDir(dir, state = emptyUnlockState(), fs = nodeUnlockFs) {
  const loaded = loadUnlocks(dir, fs);
  const r = applyUnlocks(state, loaded.records);
  const skipped = [
    ...loaded.skipped,
    ...r.skipped.map((s) => ({ file: `${s.key}.json`, errors: s.errors })),
  ];
  return { applied: r.applied, skipped, state: r.state };
}
