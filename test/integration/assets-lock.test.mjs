/**
 * TC-06 (plan.md): Missing library asset → library.verify fails; game refuses start.
 * Mutates locked files only (bible.json / preview.png), restores in finally.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, renameSync, readFileSync, writeFileSync, copyFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const FACTORY = process.env.FACTORY_BIN || '/home/bill/src/fun/game-factory/bin/factory';
const LOCK = join(ROOT, 'assets.lock.json');
const NEO_DIR = join(ROOT, 'assets/library/shinobi.neo.reference');
const NEO_BIBLE = join(NEO_DIR, 'bible.json');
const NEO_PREVIEW = join(NEO_DIR, 'preview.png');
const LIB_NEO = join(ROOT, '../assets-library/assets/shinobi.neo.reference');

function factory(args) {
  return spawnSync(FACTORY, args, { encoding: 'utf8', cwd: ROOT });
}

function verify() {
  return factory(['library', 'verify', '--project', ROOT]);
}

/** Mirror of game/scripts/bootstrap/asset_gate.gd check() for Node-side "refuses start". */
function assetGateCheck(required = 'shinobi.neo.reference') {
  if (!existsSync(LOCK)) return { ok: false, reason: 'assets.lock.json missing' };
  const bible = join(ROOT, 'assets/library', required, 'bible.json');
  if (!existsSync(bible)) return { ok: false, reason: `${required} missing` };
  return { ok: true, reason: '' };
}

function restoreNeo() {
  for (const name of ['bible.json', 'preview.png', 'reference.png']) {
    copyFileSync(join(LIB_NEO, name), join(NEO_DIR, name));
  }
}

describe('TC-06 assets.lock integrity', () => {
  it('library.verify passes on a clean install', () => {
    assert.ok(existsSync(LOCK), 'assets.lock.json must exist after Task 1 install');
    const r = verify();
    assert.equal(r.status, 0, r.stderr || r.stdout);
    assert.match(r.stdout + r.stderr, /"problems":\s*\[\s*\]/);
  });

  it('library.verify fails and AssetGate refuses start when a locked file is missing', () => {
    assert.ok(existsSync(NEO_BIBLE), 'neo bible.json must be installed before this test');
    const parked = join(NEO_DIR, '.tc06-parked-bible.json');
    try {
      renameSync(NEO_BIBLE, parked);
      const r = verify();
      assert.notEqual(r.status, 0, `library.verify must fail when a locked file is missing\n${r.stdout}${r.stderr}`);
      assert.match(r.stdout + r.stderr, /missing|TAMPERED|integrity/i);
      const gate = assetGateCheck();
      assert.equal(gate.ok, false, 'AssetGate must refuse start when neo bible is missing');
    } finally {
      if (existsSync(parked)) renameSync(parked, NEO_BIBLE);
      else restoreNeo();
    }
    assert.equal(verify().status, 0, 'verify must pass again after restore');
    assert.equal(assetGateCheck().ok, true);
  });

  it('library.verify fails when a locked file is tampered', () => {
    assert.ok(existsSync(NEO_PREVIEW));
    const before = readFileSync(NEO_PREVIEW);
    try {
      writeFileSync(NEO_PREVIEW, Buffer.concat([before, Buffer.from('x')]));
      const r = verify();
      assert.notEqual(r.status, 0, `library.verify must fail on sha256 mismatch\n${r.stdout}${r.stderr}`);
    } finally {
      writeFileSync(NEO_PREVIEW, before);
    }
    assert.equal(verify().status, 0);
  });
});
