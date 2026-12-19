/**
 * DP-01: the Godot game reads its own copies under game/data/ (res://data/...); they must equal data/.
 * Also checks the Sagano level carries what the playable mission needs.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const COPIES = ['levels/sagano-bamboo.json', 'recipes/scout-tonic.json'];

describe('game/data parity (DP-01)', () => {
  for (const rel of COPIES) {
    it(`game/data/${rel} equals data/${rel}`, () => {
      assert.equal(readFileSync(join(ROOT, 'game/data', rel), 'utf8'), readFileSync(join(ROOT, 'data', rel), 'utf8'));
    });
  }

  it('sagano level has the playable mission spawns', () => {
    const level = JSON.parse(readFileSync(join(ROOT, 'data/levels/sagano-bamboo.json'), 'utf8'));
    const mission = JSON.parse(readFileSync(join(ROOT, 'data/missions/sagano.json'), 'utf8'));
    const goal = mission.objectives.find((o) => o.kind === 'gather').count;
    const of = (kind, key, val) => level.spawns.filter((s) => s.kind === kind && (!key || s[key] === val));
    assert.equal(of('player').length, 1);
    assert.equal(of('pickup', 'item', 'bamboo-fiber').length, 1);
    assert.equal(of('pickup', 'item', 'night-lotus').length, goal);
    assert.equal(of('station', 'station', 'alembic').length, 1);
    assert.ok(of('guard').length >= 1);
    for (const g of of('guard')) assert.ok(Array.isArray(g.route) && g.route.length >= 2, `${g.id} route`);
    assert.equal(level.triggers.find((t) => t.id === 'extract-zone').once, false);
  });
});
