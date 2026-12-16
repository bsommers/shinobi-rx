/**
 * TC-01: Load cast JSON with 4 heroes + Orochi ref — all ids resolve to library assets.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  validateCast,
  resolveCastLibraryIds,
  getCastMember,
  playableMembers,
} from '../../src/core/cast.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const CAST_PATH = join(ROOT, 'data/cast.json');
const LIBRARY = join(ROOT, 'assets/library');

describe('TC-01 cast roster', () => {
  it('ships a schema-valid cast with 4 heroes + Orochi', () => {
    const cast = JSON.parse(readFileSync(CAST_PATH, 'utf8'));
    const v = validateCast(cast);
    assert.equal(v.ok, true, v.errors?.join('; '));
    assert.ok(getCastMember(cast, 'orochi'), 'orochi ref required');
    const heroes = playableMembers(cast).filter((m) => m.role !== 'antagonist');
    assert.equal(heroes.length, 4, `expected 4 playable heroes, got ${heroes.map((m) => m.id)}`);
    for (const id of ['ned', 'neo', 'kiko', 'benkai']) {
      assert.ok(getCastMember(cast, id), `missing hero ${id}`);
    }
  });

  it('resolves every libraryAssetId and lookId under assets/library', () => {
    const cast = JSON.parse(readFileSync(CAST_PATH, 'utf8'));
    const r = resolveCastLibraryIds(cast, LIBRARY, { existsSync });
    assert.equal(r.ok, true, `missing: ${r.missing.join(', ')}`);
  });

  it('rejects unknown roles and bad libraryAssetId patterns', () => {
    assert.equal(
      validateCast({
        version: 1,
        members: [{ id: 'x', libraryAssetId: 'not-shinobi', role: 'infiltrator' }],
      }).ok,
      false,
    );
    assert.equal(
      validateCast({
        version: 1,
        members: [{ id: 'x', libraryAssetId: 'shinobi.x.reference', role: 'wizard' }],
      }).ok,
      false,
    );
  });

  it('reports missing library assets without throwing', () => {
    const cast = {
      version: 1,
      members: [{
        id: 'ghost',
        libraryAssetId: 'shinobi.ghost.reference',
        role: 'npc',
        lookIds: ['look.nope'],
      }],
    };
    const r = resolveCastLibraryIds(cast, LIBRARY, { existsSync });
    assert.equal(r.ok, false);
    assert.ok(r.missing.includes('shinobi.ghost.reference'));
    assert.ok(r.missing.includes('look.nope'));
  });
});
