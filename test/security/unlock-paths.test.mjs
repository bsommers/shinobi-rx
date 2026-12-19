/**
 * UC-05: unlock drop file names are untrusted. Only `<key>.json` names matching the unlock key grammar
 * are read; traversal / absolute / dotted names are rejected before any path join.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { unlockKeyFromFileName, loadUnlocks } from '../../src/core/unlock-reader.js';

describe('UC-05 unlock file name safety', () => {
  it('rejects traversal and malformed names', () => {
    for (const bad of [
      '../etc/passwd.json', '/etc/passwd.json', 'a/b.json', '..json', '.json', '.hidden.json',
      'C:evil.json', 'a\\b.json', 'Upper.json', 'x.json.bak', 'nul\0.json', '', 'a'.repeat(65) + '.json',
    ]) {
      assert.equal(unlockKeyFromFileName(bad), null, JSON.stringify(bad));
    }
  });

  it('accepts dotted unlock keys written by Pallet Runner', () => {
    assert.equal(unlockKeyFromFileName('high-bay-bulk-aisle.cleared.neo.json'), 'high-bay-bulk-aisle.cleared.neo');
  });

  it('never reads a file whose name is unsafe', () => {
    const read = [];
    const fs = {
      readdir: () => ['../escape.json', 'ok.json'],
      readFile: (p) => {
        read.push(p);
        return JSON.stringify({ sourceGame: 'pallet-runner', key: 'ok', kind: 'cosmetic' });
      },
    };
    const r = loadUnlocks('/u', fs);
    assert.deepEqual(read, ['/u/ok.json']);
    assert.deepEqual(r.records.map((x) => x.key), ['ok']);
    assert.equal(r.skipped[0].file, '../escape.json');
  });
});
