/**
 * TC-02: Sagano harvest completes under bot — status=cleared, Night-Lotus ≥ goal.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { runSaganoLoop } from '../../src/sim/sagano-loop.js';
import { validateMission } from '../../src/core/mission.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const mission = JSON.parse(readFileSync(join(ROOT, 'data/missions/sagano.json'), 'utf8'));
const cast = JSON.parse(readFileSync(join(ROOT, 'data/cast.json'), 'utf8'));
const recipe = JSON.parse(readFileSync(join(ROOT, 'data/recipes/scout-tonic.json'), 'utf8'));

describe('TC-02 Sagano mission botplay', () => {
  it('clears Sagano with night-lotus >= goal under seed=1', () => {
    assert.equal(validateMission(mission, cast).ok, true);
    const r = runSaganoLoop({ mission, cast, recipe, seed: 1, castId: 'neo' });
    assert.equal(r.status, 'cleared', r.errors?.join('; '));
    assert.ok(r.nightLotus >= r.lotusGoal, `lotus ${r.nightLotus} < goal ${r.lotusGoal}`);
    assert.equal(r.lotusGoal, 3);
    assert.ok(r.log.some((e) => e.phase === 'scout'));
    assert.ok(r.log.some((e) => e.phase === 'synthesize' && e.ok));
    assert.ok(r.log.some((e) => e.phase === 'infiltrate'));
    assert.ok(r.log.some((e) => e.phase === 'gather'));
    assert.ok(r.log.some((e) => e.phase === 'deliver'));
  });

  it('clears for multiple seeds (bot always gathers at least the goal)', () => {
    for (const seed of [1, 2, 3, 4, 5]) {
      const r = runSaganoLoop({ mission, cast, recipe, seed, castId: 'kiko' });
      assert.equal(r.status, 'cleared', `seed ${seed}: ${r.errors?.join('; ')}`);
      assert.ok(r.nightLotus >= 3);
    }
  });
});
