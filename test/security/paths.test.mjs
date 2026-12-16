/**
 * TC-07: Path traversal in mission asset path → rejected by safe path rules.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import {
  isSafeRel,
  resolveInside,
  missionLevelRel,
  resolveMissionLevelPath,
} from '../../src/core/paths.js';
import { validateMissionShape } from '../../src/core/mission.js';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..');
const LEVELS = join(ROOT, 'data/levels');

const TRAVERSAL = [
  '../secret',
  '../../etc/passwd',
  '/etc/passwd',
  'C:/Windows/system.ini',
  'a\\b',
  './sagano-bamboo',
  'sagano-bamboo/../x',
  'foo//bar',
  '..',
  '.',
  '',
  'a/\0/b',
];

describe('TC-07 safe path rules', () => {
  it('isSafeRel rejects traversal / absolute / dotted segments', () => {
    for (const bad of TRAVERSAL) {
      assert.equal(isSafeRel(bad), false, `expected unsafe: ${JSON.stringify(bad)}`);
    }
    assert.equal(isSafeRel('sagano-bamboo'), true);
    assert.equal(isSafeRel('levels/sagano-bamboo.json'), true);
  });

  it('resolveInside throws when rel would escape root', () => {
    const base = mkdtempSync(join(tmpdir(), 'shinobi-paths-'));
    try {
      mkdirSync(join(base, 'levels'));
      writeFileSync(join(base, 'levels', 'ok.json'), '{}');
      assert.equal(resolveInside(base, 'levels/ok.json'), join(base, 'levels', 'ok.json'));
      assert.throws(() => resolveInside(base, '../outside'), /unsafe path|escapes/);
      assert.throws(() => resolveInside(base, 'levels/../../etc/passwd'), /unsafe path|escapes/);
    } finally {
      rmSync(base, { recursive: true, force: true });
    }
  });

  it('missionLevelRel rejects traversal levelIds and accepts sagano-bamboo', () => {
    assert.equal(missionLevelRel('sagano-bamboo'), 'sagano-bamboo.json');
    for (const bad of ['../x', 'a/b', '/abs', 'x\\y', '..', '']) {
      assert.equal(missionLevelRel(bad), null, bad);
    }
  });

  it('resolveMissionLevelPath refuses traversal and resolves shipped level', () => {
    const bad = resolveMissionLevelPath(LEVELS, '../../etc/passwd');
    assert.equal(bad.ok, false);
    assert.match(bad.error, /unsafe|reject|escape/i);

    const good = resolveMissionLevelPath(LEVELS, 'sagano-bamboo');
    assert.equal(good.ok, true, good.error);
    assert.ok(existsSync(good.path));
    assert.ok(good.path.startsWith(LEVELS));
  });

  it('validateMissionShape rejects traversal levelId (mission must not start)', () => {
    const base = {
      id: 'x',
      title: 't',
      objectives: [{ id: 'o', kind: 'gather', target: 't' }],
    };
    const ok = validateMissionShape({ ...base, levelId: 'sagano-bamboo' });
    assert.equal(ok.ok, true, ok.errors?.join('; '));

    const bad = validateMissionShape({ ...base, levelId: '../etc/passwd' });
    assert.equal(bad.ok, false);
    assert.ok(bad.errors.some((e) => /levelId|unsafe|path/i.test(e)));
  });
});
