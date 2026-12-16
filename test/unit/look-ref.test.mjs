import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { validateLookRef, resolveLookRefLibraryIds } from '../../src/core/look-ref.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const FIXTURE = join(ROOT, 'data/look-refs/cyber-shinobi.json');
const LIBRARY = join(ROOT, 'assets/library');

describe('look-ref contract', () => {
  it('validates the shipped cyber-shinobi look-ref and resolves library ids', () => {
    const def = JSON.parse(readFileSync(FIXTURE, 'utf8'));
    const v = validateLookRef(def);
    assert.equal(v.ok, true, v.errors?.join('; '));
    const r = resolveLookRefLibraryIds(def, LIBRARY, { existsSync });
    assert.equal(r.ok, true, `missing: ${r.missing.join(', ')}`);
  });

  it('rejects empty outfitIds and bad artStyleId', () => {
    assert.equal(validateLookRef({ artStyleId: 'look.x', outfitIds: [] }).ok, false);
    assert.equal(validateLookRef({ artStyleId: 'style.x', outfitIds: ['look.y'] }).ok, false);
  });
});
