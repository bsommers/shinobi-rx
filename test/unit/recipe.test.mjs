/**
 * TC-03: Empty recipe ingredients → typed validation error; no craft.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { validateRecipe, craft } from '../../src/core/recipe.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const SCOUT = JSON.parse(readFileSync(join(ROOT, 'data/recipes/scout-tonic.json'), 'utf8'));

describe('TC-03 recipe craft', () => {
  it('rejects empty inputs and does not craft', () => {
    const empty = { id: 'broken', inputs: [], output: { itemId: 'x', count: 1 } };
    const v = validateRecipe(empty);
    assert.equal(v.ok, false);
    assert.ok(v.errors.some((e) => /empty|at least one ingredient/i.test(e)));
    const c = craft(empty, { 'spirit-water': 99 });
    assert.equal(c.ok, false);
    assert.equal(c.crafted, null);
  });

  it('crafts scout-tonic when ingredients are present', () => {
    const v = validateRecipe(SCOUT);
    assert.equal(v.ok, true, v.errors?.join('; '));
    const c = craft(SCOUT, { 'spirit-water': 1, 'bamboo-fiber': 1 });
    assert.equal(c.ok, true, c.errors?.join('; '));
    assert.deepEqual(c.crafted, { itemId: 'scout-tonic', count: 1 });
    assert.equal(c.inventory['scout-tonic'], 1);
    assert.equal(c.inventory['spirit-water'], undefined);
  });

  it('fails craft on insufficient ingredients without mutating caller inventory', () => {
    const inv = { 'spirit-water': 1 };
    const before = JSON.stringify(inv);
    const c = craft(SCOUT, inv);
    assert.equal(c.ok, false);
    assert.equal(JSON.stringify(inv), before);
  });
});
