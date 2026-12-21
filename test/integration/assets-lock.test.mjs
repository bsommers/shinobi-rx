/**
 * TC-06 (plan.md): Missing library asset → library.verify fails; game refuses start.
 * Mutations run on a throwaway copy of the installed assets (never the real tree),
 * so tests running in parallel (pages-site reads neo's bible.json) never see a
 * half-mutated install.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import {
  existsSync, renameSync, readFileSync, writeFileSync, copyFileSync,
  linkSync, mkdirSync, mkdtempSync, rmSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const FACTORY = process.env.FACTORY_BIN || '/home/bill/src/fun/game-factory/bin/factory';
const LOCK = join(ROOT, 'assets.lock.json');
const NEO_DEST = 'assets/library/shinobi.neo.reference';

/**
 * Throwaway project holding assets.lock.json plus every locked file.
 * Files are hard-linked (verify rejects symlinks) except under `copyDest`,
 * which gets real copies because the tests write into them.
 */
function makeScratchProject(copyDest = NEO_DEST) {
  const dir = mkdtempSync(join(tmpdir(), 'shinobi-tc06-'));
  copyFileSync(LOCK, join(dir, 'assets.lock.json'));
  const lock = JSON.parse(readFileSync(LOCK, 'utf8'));
  for (const asset of lock.assets) {
    for (const f of asset.files) {
      const rel = join(asset.dest, f.path);
      const src = join(ROOT, rel);
      const dst = join(dir, rel);
      mkdirSync(dirname(dst), { recursive: true });
      if (asset.dest === copyDest) { copyFileSync(src, dst); continue; }
      try { linkSync(src, dst); } catch { copyFileSync(src, dst); }
    }
  }
  return dir;
}

function verify(project) {
  return spawnSync(FACTORY, ['library', 'verify', '--project', project], { encoding: 'utf8', cwd: project });
}

/** Mirror of game/scripts/bootstrap/asset_gate.gd check() for Node-side "refuses start". */
function assetGateCheck(project, required = 'shinobi.neo.reference') {
  if (!existsSync(join(project, 'assets.lock.json'))) return { ok: false, reason: 'assets.lock.json missing' };
  const bible = join(project, 'assets/library', required, 'bible.json');
  if (!existsSync(bible)) return { ok: false, reason: `${required} missing` };
  return { ok: true, reason: '' };
}

describe('TC-06 assets.lock integrity', () => {
  it('library.verify passes on a clean install', () => {
    assert.ok(existsSync(LOCK), 'assets.lock.json must exist after Task 1 install');
    const r = verify(ROOT);
    assert.equal(r.status, 0, r.stderr || r.stdout);
    assert.match(r.stdout + r.stderr, /"problems":\s*\[\s*\]/);
  });

  it('library.verify fails and AssetGate refuses start when a locked file is missing', () => {
    const project = makeScratchProject();
    try {
      const bible = join(project, NEO_DEST, 'bible.json');
      const parked = join(project, NEO_DEST, '.tc06-parked-bible.json');
      assert.equal(verify(project).status, 0, 'scratch copy must verify before mutation');
      renameSync(bible, parked);
      const r = verify(project);
      assert.notEqual(r.status, 0, `library.verify must fail when a locked file is missing\n${r.stdout}${r.stderr}`);
      assert.match(r.stdout + r.stderr, /missing|TAMPERED|integrity/i);
      assert.equal(assetGateCheck(project).ok, false, 'AssetGate must refuse start when neo bible is missing');
      renameSync(parked, bible);
      assert.equal(verify(project).status, 0, 'verify must pass again after restore');
      assert.equal(assetGateCheck(project).ok, true);
    } finally {
      rmSync(project, { recursive: true, force: true });
    }
  });

  it('library.verify fails when a locked file is tampered', () => {
    const project = makeScratchProject();
    try {
      const preview = join(project, NEO_DEST, 'preview.png');
      const before = readFileSync(preview);
      writeFileSync(preview, Buffer.concat([before, Buffer.from('x')]));
      const r = verify(project);
      assert.notEqual(r.status, 0, `library.verify must fail on sha256 mismatch\n${r.stdout}${r.stderr}`);
      writeFileSync(preview, before);
      assert.equal(verify(project).status, 0);
    } finally {
      rmSync(project, { recursive: true, force: true });
    }
  });
});
