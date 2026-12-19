/**
 * Runtime mirror of contracts/cross-progression.schema.json (Task 5). Same rules Pallet Runner writes with.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { validateUnlock, UNLOCK_KINDS } from '../../src/core/cross-progression.js';

const base = { sourceGame: 'pallet-runner', key: 'a', kind: 'cosmetic' };

describe('cross-progression validateUnlock', () => {
  it('UNLOCK_KINDS matches the schema enum', () => {
    const schema = JSON.parse(readFileSync(new URL('../../contracts/cross-progression.schema.json', import.meta.url), 'utf8'));
    assert.deepEqual(UNLOCK_KINDS, schema.properties.kind.enum);
  });

  it('accepts a minimal record and the Pallet sample fixture', () => {
    assert.deepEqual(validateUnlock(base), { ok: true, errors: [] });
    const sample = JSON.parse(readFileSync(fileURLToPath(new URL('../fixtures/sample-unlock.json', import.meta.url)), 'utf8'));
    assert.deepEqual(validateUnlock(sample), { ok: true, errors: [] });
  });

  it('rejects non-objects, unknown fields, wrong sourceGame, bad key, bad kind', () => {
    for (const bad of [null, undefined, 'x', 1, []]) assert.equal(validateUnlock(bad).ok, false);
    assert.equal(validateUnlock({ ...base, extra: 1 }).ok, false);
    assert.equal(validateUnlock({ ...base, sourceGame: 'other-game' }).ok, false);
    for (const key of ['Upper', '1start', 'has space', 'bad/slash', '', 'a'.repeat(65)]) {
      assert.equal(validateUnlock({ ...base, key }).ok, false, key);
    }
    assert.equal(validateUnlock({ ...base, kind: 'gold' }).ok, false);
  });

  it('rejects a non-object payload and an overlong earnedAt', () => {
    assert.equal(validateUnlock({ ...base, payload: 'nope' }).ok, false);
    assert.equal(validateUnlock({ ...base, payload: [] }).ok, false);
    assert.equal(validateUnlock({ ...base, earnedAt: 'x'.repeat(41) }).ok, false);
  });
});
