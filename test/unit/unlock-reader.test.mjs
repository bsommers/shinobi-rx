/**
 * Task 5 unlock consume — UC-01..UC-04, UC-06 (apply semantics + in-memory fs loader).
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import {
  emptyUnlockState,
  applyUnlock,
  applyUnlocks,
  loadUnlocks,
  MAX_UNLOCK_FILES,
  MAX_UNLOCK_BYTES,
} from '../../src/core/unlock-reader.js';

const sample = JSON.parse(readFileSync(fileURLToPath(new URL('../fixtures/sample-unlock.json', import.meta.url)), 'utf8'));
const potion = (count = 2, key = 'high-bay.potion') => ({
  sourceGame: 'pallet-runner', key, kind: 'potion', payload: { itemId: 'scout-tonic', count },
});

/** In-memory fs seam: one directory `dir` holding { [name]: text }. */
function memFs(files, dir = '/u') {
  return {
    readdir: (d) => {
      if (d !== dir) throw Object.assign(new Error('ENOENT'), { code: 'ENOENT' });
      return Object.keys(files);
    },
    readFile: (p) => {
      const name = p.slice(dir.length + 1);
      if (!(name in files)) throw new Error('ENOENT');
      return files[name];
    },
  };
}

describe('UC-01 cosmetic unlock', () => {
  it('records the unlock without touching craft inventory', () => {
    const start = { ...emptyUnlockState(), inventory: { 'spirit-water': 1 } };
    const r = applyUnlock(start, sample);
    assert.equal(r.ok, true, r.errors.join('; '));
    assert.deepEqual(r.state.inventory, { 'spirit-water': 1 });
    assert.deepEqual(r.state.unlocks[sample.key], sample);
    assert.equal(r.state.slots, 0);
    assert.deepEqual(start.unlocks, {}, 'caller state not mutated');
  });

  it('weapon-skin also lands in unlocks only', () => {
    const r = applyUnlock(emptyUnlockState(), { sourceGame: 'pallet-runner', key: 'skin.neo', kind: 'weapon-skin' });
    assert.equal(r.ok, true);
    assert.deepEqual(r.state.inventory, {});
    assert.ok(r.state.unlocks['skin.neo']);
  });
});

describe('UC-02 potion + inventory-slot grants', () => {
  it('potion with payload.itemId/count adds to inventory', () => {
    const r = applyUnlock(emptyUnlockState(), potion(2));
    assert.equal(r.ok, true, r.errors.join('; '));
    assert.equal(r.state.inventory['scout-tonic'], 2);
  });

  it('potion without payload item just records the unlock', () => {
    const r = applyUnlock(emptyUnlockState(), { sourceGame: 'pallet-runner', key: 'p', kind: 'potion' });
    assert.equal(r.ok, true);
    assert.deepEqual(r.state.inventory, {});
    assert.ok(r.state.unlocks.p);
  });

  it('rejects potion payloads with a bad itemId or count', () => {
    for (const payload of [
      { itemId: 'Bad Id', count: 1 },
      { itemId: '../x', count: 1 },
      { itemId: 'scout-tonic', count: 0 },
      { itemId: 'scout-tonic', count: 1.5 },
      { itemId: 'scout-tonic', count: 100 },
      { itemId: 'scout-tonic' },
    ]) {
      const r = applyUnlock(emptyUnlockState(), { sourceGame: 'pallet-runner', key: 'p', kind: 'potion', payload });
      assert.equal(r.ok, false, JSON.stringify(payload));
      assert.deepEqual(r.state, emptyUnlockState(), 'no partial apply');
    }
  });

  it('inventory-slot increments slots', () => {
    const r = applyUnlock(emptyUnlockState(), { sourceGame: 'pallet-runner', key: 'slot.a', kind: 'inventory-slot' });
    assert.equal(r.ok, true);
    assert.equal(r.state.slots, 1);
  });
});

describe('UC-04 invalid records', () => {
  it('rejects schema-invalid records with no state change', () => {
    for (const bad of [null, { ...sample, sourceGame: 'other-game' }, { ...sample, extra: 1 }, { ...sample, kind: 'gold' }]) {
      const r = applyUnlock(emptyUnlockState(), bad);
      assert.equal(r.ok, false);
      assert.deepEqual(r.state, emptyUnlockState());
    }
  });
});

describe('UC-06 idempotency', () => {
  it('re-applying the same key does not re-grant potions or slots', () => {
    let s = emptyUnlockState();
    for (let i = 0; i < 3; i++) {
      s = applyUnlock(s, potion(2)).state;
      s = applyUnlock(s, { sourceGame: 'pallet-runner', key: 'slot.a', kind: 'inventory-slot' }).state;
      s = applyUnlock(s, sample).state;
    }
    assert.equal(s.inventory['scout-tonic'], 2);
    assert.equal(s.slots, 1);
    assert.equal(Object.keys(s.unlocks).length, 3);
  });

  it('a later record for the same key replaces the stored record (last-write-wins)', () => {
    const later = { ...sample, earnedAt: '2026-02-01T00:00:00.000Z' };
    const s = applyUnlocks(emptyUnlockState(), [sample, later]).state;
    assert.equal(s.unlocks[sample.key].earnedAt, later.earnedAt);
  });
});

describe('loadUnlocks (in-memory fs)', () => {
  it('UC-03: empty or missing dir yields no records and no errors', () => {
    assert.deepEqual(loadUnlocks('/u', memFs({})), { records: [], skipped: [] });
    assert.deepEqual(loadUnlocks('/missing', memFs({})), { records: [], skipped: [] });
  });

  it('loads valid files in sorted order and skips bad JSON, wrong shape, and key/filename mismatch', () => {
    const files = {
      'b.json': JSON.stringify({ sourceGame: 'pallet-runner', key: 'b', kind: 'cosmetic' }),
      'a.json': JSON.stringify({ sourceGame: 'pallet-runner', key: 'a', kind: 'cosmetic' }),
      'broken.json': '{not json',
      'wrong.json': JSON.stringify({ sourceGame: 'other-game', key: 'wrong', kind: 'cosmetic' }),
      'mismatch.json': JSON.stringify({ sourceGame: 'pallet-runner', key: 'other', kind: 'cosmetic' }),
      'notes.txt': 'ignored',
    };
    const r = loadUnlocks('/u', memFs(files));
    assert.deepEqual(r.records.map((x) => x.key), ['a', 'b']);
    assert.deepEqual(r.skipped.map((x) => x.file).sort(), ['broken.json', 'mismatch.json', 'wrong.json']);
    for (const s of r.skipped) assert.ok(s.errors.length > 0);
  });

  it('skips files over MAX_UNLOCK_BYTES and caps the file count at MAX_UNLOCK_FILES', () => {
    const big = { 'big.json': JSON.stringify({ sourceGame: 'pallet-runner', key: 'big', kind: 'cosmetic', payload: { pad: 'x'.repeat(MAX_UNLOCK_BYTES) } }) };
    const r1 = loadUnlocks('/u', memFs(big));
    assert.equal(r1.records.length, 0);
    assert.equal(r1.skipped[0].file, 'big.json');

    const many = {};
    for (let i = 0; i < MAX_UNLOCK_FILES + 5; i++) {
      const key = `k${String(i).padStart(4, '0')}`;
      many[`${key}.json`] = JSON.stringify({ sourceGame: 'pallet-runner', key, kind: 'cosmetic' });
    }
    const r2 = loadUnlocks('/u', memFs(many));
    assert.equal(r2.records.length, MAX_UNLOCK_FILES);
    assert.ok(r2.skipped.some((s) => s.errors.some((e) => e.includes('limit'))));
  });
});
