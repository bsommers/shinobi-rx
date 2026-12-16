/**
 * Safe path rules for mission / level asset resolution (TC-07).
 * Mission JSON fields that become filesystem paths must stay under an allowed root.
 */
import { resolve, sep } from 'node:path';

export const MAX_PATH_LEN = 240;

/** Level ids are a single safe segment (no slashes); mirrors mission id grammar. */
const LEVEL_ID_RE = /^[a-z][a-z0-9-]{0,63}$/;

/**
 * True when p is a safe relative POSIX path: no abs, drive letter, backslash, NUL,
 * or "." / ".." / empty segments.
 */
export function isSafeRel(p) {
  if (typeof p !== 'string' || !p || p.length > MAX_PATH_LEN) return false;
  if (p.includes('\0') || p.includes('\\') || p.startsWith('/') || /^[a-zA-Z]:/.test(p)) {
    return false;
  }
  return p.split('/').every((s) => s !== '' && s !== '.' && s !== '..');
}

/**
 * Resolve rel under root. Throws on unsafe rel or when the resolved path escapes root.
 * @returns {string} absolute path
 */
export function resolveInside(root, rel) {
  if (!isSafeRel(rel)) throw new Error(`unsafe path: ${JSON.stringify(rel)}`);
  if (typeof root !== 'string' || !root) throw new Error('root required');
  const base = resolve(root);
  const abs = resolve(base, rel);
  if (abs !== base && !abs.startsWith(base + sep)) {
    throw new Error(`path escapes root: ${rel}`);
  }
  return abs;
}

/**
 * Map a mission levelId to a relative file under a levels root (`<id>.json`).
 * Returns null when the id is not a single safe segment.
 */
export function missionLevelRel(levelId) {
  if (typeof levelId !== 'string' || !LEVEL_ID_RE.test(levelId)) return null;
  if (!isSafeRel(levelId) || levelId.includes('/')) return null;
  return `${levelId}.json`;
}

/**
 * Resolve mission level asset path under levelsRoot. Never throws — returns { ok, path?, error? }.
 */
export function resolveMissionLevelPath(levelsRoot, levelId) {
  const rel = missionLevelRel(levelId);
  if (!rel) {
    return { ok: false, error: `unsafe or invalid levelId (rejected by safe path rules): ${JSON.stringify(levelId)}` };
  }
  try {
    const path = resolveInside(levelsRoot, rel);
    return { ok: true, path, rel };
  } catch (e) {
    return { ok: false, error: e.message };
  }
}
