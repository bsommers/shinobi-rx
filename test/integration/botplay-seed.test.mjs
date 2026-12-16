/**
 * TC-05: Replay same seed botplay twice → byte-identical summary JSON.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { runSaganoLoop, summaryJson } from '../../src/sim/sagano-loop.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const mission = JSON.parse(readFileSync(join(ROOT, 'data/missions/sagano.json'), 'utf8'));
const cast = JSON.parse(readFileSync(join(ROOT, 'data/cast.json'), 'utf8'));
const recipe = JSON.parse(readFileSync(join(ROOT, 'data/recipes/scout-tonic.json'), 'utf8'));

describe('TC-05 botplay seed idempotency', () => {
  it('same seed produces byte-identical summary JSON (in-process)', () => {
    const a = summaryJson(runSaganoLoop({ mission, cast, recipe, seed: 7, castId: 'neo' }));
    const b = summaryJson(runSaganoLoop({ mission, cast, recipe, seed: 7, castId: 'neo' }));
    assert.equal(a, b);
    assert.match(a, /"status":"cleared"/);
  });

  it('CLI botplay twice with seed=1 is byte-identical', () => {
    const run = () => spawnSync(
      process.execPath,
      ['tools/botplay-sagano.mjs', '--seed', '1', '--cast', 'neo'],
      { encoding: 'utf8', cwd: ROOT },
    );
    const r1 = run();
    const r2 = run();
    assert.equal(r1.status, 0, r1.stderr);
    assert.equal(r2.status, 0, r2.stderr);
    assert.equal(r1.stdout, r2.stdout);
  });
});
