/**
 * UC-07: consume a real fixture directory (1 good + 1 bad) through the Node fs adapter and the CLI.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { consumeUnlockDir } from '../../src/core/unlock-reader-node.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const DIR = join(ROOT, 'test/fixtures/unlocks');
const CLI = join(ROOT, 'tools/consume-unlocks.mjs');

describe('UC-07 unlock consume (fixture dir)', () => {
  it('applies the good unlock and reports the bad one', () => {
    const r = consumeUnlockDir(DIR);
    assert.deepEqual(r.applied, ['high-bay-bulk-aisle.cleared.neo']);
    assert.deepEqual(r.skipped.map((s) => s.file), ['bad-source.json']);
    assert.ok(r.state.unlocks['high-bay-bulk-aisle.cleared.neo']);
    assert.deepEqual(r.state.inventory, {});
  });

  it('CLI prints the same summary deterministically', () => {
    const run = () => execFileSync('node', [CLI, '--dir', DIR], { encoding: 'utf8' });
    const a = run();
    assert.equal(a, run());
    const out = JSON.parse(a);
    assert.deepEqual(out.applied, ['high-bay-bulk-aisle.cleared.neo']);
    assert.equal(out.skipped.length, 1);
  });

  it('CLI on a missing dir succeeds with nothing applied', () => {
    const out = JSON.parse(execFileSync('node', [CLI, '--dir', join(ROOT, 'test/fixtures/no-such-dir')], { encoding: 'utf8' }));
    assert.deepEqual(out.applied, []);
    assert.deepEqual(out.skipped, []);
  });
});
