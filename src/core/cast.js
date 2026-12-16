/**
 * Cast roster loader — runtime mirror of contracts/cast.schema.json.
 * Resolves libraryAssetId / lookIds against an installed assets/library (or a library root).
 */
const ID_RE = /^[a-z][a-z0-9-]{0,31}$/;
const LIB_ID_RE = /^shinobi\.[a-z0-9.-]+$/;
const LOOK_ID_RE = /^look\.[a-z0-9.-]+$/;
const ROLES = new Set([
  'guild-master', 'infiltrator', 'demolitions-flora', 'vanguard', 'antagonist', 'npc',
]);
const ALLOWED_KEYS = new Set(['id', 'libraryAssetId', 'role', 'lookIds', 'playable']);
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

/** Validate a cast.json document. Returns { ok, errors }. Never throws. */
export function validateCast(def) {
  const errors = [];
  if (!isObj(def)) return { ok: false, errors: ['cast must be a JSON object'] };
  if (!Number.isInteger(def.version) || def.version < 1) {
    errors.push('version must be an integer >= 1');
  }
  if (!Array.isArray(def.members) || !def.members.length) {
    errors.push('members must be a non-empty array');
    return { ok: false, errors };
  }
  for (const k of Object.keys(def)) {
    if (k !== 'version' && k !== 'members') errors.push(`unknown field "${k}"`);
  }
  const seen = new Set();
  def.members.forEach((m, i) => {
    if (!isObj(m)) { errors.push(`members[${i}] must be an object`); return; }
    for (const k of Object.keys(m)) {
      if (!ALLOWED_KEYS.has(k)) errors.push(`members[${i}]: unknown field "${k}"`);
    }
    if (typeof m.id !== 'string' || !ID_RE.test(m.id)) {
      errors.push(`members[${i}].id must match ^[a-z][a-z0-9-]{0,31}$`);
    } else {
      if (seen.has(m.id)) errors.push(`members[${i}].id "${m.id}" is duplicated`);
      seen.add(m.id);
    }
    if (typeof m.libraryAssetId !== 'string' || !LIB_ID_RE.test(m.libraryAssetId)) {
      errors.push(`members[${i}].libraryAssetId must match ^shinobi\\.[a-z0-9.-]+$`);
    }
    if (!ROLES.has(m.role)) {
      errors.push(`members[${i}].role must be one of ${[...ROLES].join('|')}`);
    }
    if (m.lookIds !== undefined) {
      if (!Array.isArray(m.lookIds)) errors.push(`members[${i}].lookIds must be an array`);
      else {
        m.lookIds.forEach((lid, j) => {
          if (typeof lid !== 'string' || !LOOK_ID_RE.test(lid)) {
            errors.push(`members[${i}].lookIds[${j}] must match ^look\\.[a-z0-9.-]+$`);
          }
        });
      }
    }
    if (m.playable !== undefined && typeof m.playable !== 'boolean') {
      errors.push(`members[${i}].playable must be a boolean`);
    }
  });
  return { ok: errors.length === 0, errors };
}

/**
 * Resolve every libraryAssetId and lookId against a library root that contains
 * `<id>/asset.json` (installed dest or raw library assets/ dir).
 * @returns {{ ok: boolean, missing: string[], errors: string[] }}
 */
export function resolveCastLibraryIds(def, libraryRoot, { existsSync } = {}) {
  const missing = [];
  const errors = [];
  if (typeof existsSync !== 'function') {
    return { ok: false, missing, errors: ['existsSync required'] };
  }
  if (!isObj(def) || !Array.isArray(def.members)) {
    return { ok: false, missing, errors: ['cast.members required'] };
  }
  if (typeof libraryRoot !== 'string' || !libraryRoot) {
    return { ok: false, missing, errors: ['libraryRoot required'] };
  }
  const join = (a, b) => `${a.replace(/\/$/, '')}/${b}`;
  const present = (id) => existsSync(join(libraryRoot, id, 'asset.json'));
  for (const m of def.members) {
    if (!m?.libraryAssetId) continue;
    if (!present(m.libraryAssetId)) missing.push(m.libraryAssetId);
    for (const lid of m.lookIds || []) {
      if (!present(lid)) missing.push(lid);
    }
  }
  return { ok: missing.length === 0, missing: [...new Set(missing)], errors };
}

export function getCastMember(cast, id) {
  return cast?.members?.find((m) => m.id === id) ?? null;
}

export function castMemberIds(cast) {
  return (cast?.members || []).map((m) => m.id);
}

export function playableMembers(cast) {
  return (cast?.members || []).filter((m) => m.playable !== false);
}
