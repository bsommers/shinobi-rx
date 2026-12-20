/**
 * TC-04: Mission references unknown character id → fail validate; do not start.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { validateMission, validateMissionShape } from '../../src/core/mission.js';
import { validateCast } from '../../src/core/cast.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const CAST = JSON.parse(readFileSync(join(ROOT, 'data/cast.json'), 'utf8'));
const FIXTURE = JSON.parse(readFileSync(join(ROOT, 'data/missions/_fixture-hub-scout.json'), 'utf8'));

describe('TC-04 mission cast binding', () => {
  it('accepts a schema-valid mission whose allowedCast are known members', () => {
    assert.equal(validateCast(CAST).ok, true);
    const v = validateMission(FIXTURE, CAST);
    assert.equal(v.ok, true, v.errors?.join('; '));
    assert.equal(v.canStart, true);
  });

  it('fails validate and sets canStart=false for an unknown character id', () => {
    const bad = {
      ...FIXTURE,
      allowedCast: ['neo', 'not-a-real-shinobi'],
    };
    const v = validateMission(bad, CAST);
    assert.equal(v.ok, false);
    assert.equal(v.canStart, false);
    assert.ok(v.errors.some((e) => /unknown character id/.test(e)));
  });

  it('shape validation alone does not catch unknown cast ids', () => {
    const bad = { ...FIXTURE, allowedCast: ['totally-fake'] };
    assert.equal(validateMissionShape(bad).ok, true, 'pattern-valid fake id passes shape');
    assert.equal(validateMission(bad, CAST).canStart, false);
  });

  it('accepts every playable mission and rejects an unsafe recipeId', () => {
    for (const id of ['sagano', 'castle']) {
      const m = JSON.parse(readFileSync(join(ROOT, `data/missions/${id}.json`), 'utf8'));
      const v = validateMission(m, CAST);
      assert.equal(v.ok, true, `${id}: ${v.errors?.join('; ')}`);
    }
    const bad = { ...FIXTURE, recipeId: '../secrets' };
    assert.ok(validateMissionShape(bad).errors.some((e) => /recipeId/.test(e)));
  });
});
