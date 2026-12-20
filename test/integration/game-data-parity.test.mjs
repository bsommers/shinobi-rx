/**
 * DP-01: the Godot game reads its own copies under game/data/ (res://data/...); they must equal data/.
 * Also checks each playable mission's level carries what the mission needs.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const MISSIONS = ['sagano', 'castle'];
const COPIES = [
  'levels/sagano-bamboo.json', 'levels/castle-courtyard.json',
  'recipes/scout-tonic.json', 'recipes/shade-draught.json',
  ...MISSIONS.map((id) => `missions/${id}.json`),
];
const readJson = (rel) => JSON.parse(readFileSync(join(ROOT, rel), 'utf8'));

describe('game/data parity (DP-01)', () => {
  for (const rel of COPIES) {
    it(`game/data/${rel} equals data/${rel}`, () => {
      assert.equal(readFileSync(join(ROOT, 'game/data', rel), 'utf8'), readFileSync(join(ROOT, 'data', rel), 'utf8'));
    });
  }

  for (const id of MISSIONS) {
    it(`${id} level has the playable mission spawns`, () => {
      const mission = readJson(`data/missions/${id}.json`);
      const level = readJson(`data/levels/${mission.levelId}.json`);
      const recipe = readJson(`data/recipes/${mission.recipeId}.json`);
      const gather = mission.objectives.find((o) => o.kind === 'gather');
      const ingredient = recipe.inputs.find((i) => i.itemId !== 'spirit-water').itemId;
      const of = (kind, key, val) => level.spawns.filter((s) => s.kind === kind && (!key || s[key] === val));
      assert.equal(of('player').length, 1);
      assert.equal(of('pickup', 'item', ingredient).length, 1, `one ${ingredient}`);
      assert.equal(of('pickup', 'item', gather.target).length, gather.count, `${gather.count} ${gather.target}`);
      assert.equal(of('station', 'station', 'alembic').length, 1);
      assert.ok(of('guard').length >= 1);
      for (const g of of('guard')) assert.ok(Array.isArray(g.route) && g.route.length >= 2, `${g.id} route`);
      assert.equal(level.triggers.find((t) => t.id === 'extract-zone').once, false);
    });
  }
});
