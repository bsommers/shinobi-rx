/**
 * Look composition reference — runtime mirror of contracts/look-ref.schema.json.
 */
const LOOK_ID_RE = /^look\.[a-z0-9.-]+$/;
const ALLOWED_KEYS = new Set(['artStyleId', 'outfitIds', 'excludeIdentity', 'notes']);
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

/** Validate a look-ref document. Returns { ok, errors }. Never throws. */
export function validateLookRef(def) {
  const errors = [];
  if (!isObj(def)) return { ok: false, errors: ['look-ref must be a JSON object'] };
  for (const k of Object.keys(def)) {
    if (!ALLOWED_KEYS.has(k)) errors.push(`unknown field "${k}"`);
  }
  if (typeof def.artStyleId !== 'string' || !LOOK_ID_RE.test(def.artStyleId)) {
    errors.push('artStyleId must match ^look\\.[a-z0-9.-]+$');
  }
  if (!Array.isArray(def.outfitIds) || def.outfitIds.length < 1) {
    errors.push('outfitIds must be a non-empty array');
  } else {
    def.outfitIds.forEach((id, i) => {
      if (typeof id !== 'string' || !LOOK_ID_RE.test(id)) {
        errors.push(`outfitIds[${i}] must match ^look\\.[a-z0-9.-]+$`);
      }
    });
  }
  if (def.excludeIdentity !== undefined && typeof def.excludeIdentity !== 'boolean') {
    errors.push('excludeIdentity must be a boolean');
  }
  if (def.notes !== undefined) {
    if (typeof def.notes !== 'string') errors.push('notes must be a string');
    else if (def.notes.length > 2000) errors.push('notes maxLength 2000');
  }
  return { ok: errors.length === 0, errors };
}

/**
 * Ensure artStyleId + outfitIds exist under libraryRoot (`<id>/asset.json`).
 */
export function resolveLookRefLibraryIds(def, libraryRoot, { existsSync } = {}) {
  const missing = [];
  const errors = [];
  if (!isObj(def)) return { ok: false, missing, errors: ['look-ref required'] };
  if (typeof libraryRoot !== 'string' || !libraryRoot) {
    return { ok: false, missing, errors: ['libraryRoot required'] };
  }
  if (typeof existsSync !== 'function') {
    return { ok: false, missing, errors: ['existsSync required'] };
  }
  const join = (a, b) => `${a.replace(/\/$/, '')}/${b}`;
  const present = (id) => existsSync(join(libraryRoot, id, 'asset.json'));
  if (def.artStyleId && !present(def.artStyleId)) missing.push(def.artStyleId);
  for (const id of def.outfitIds || []) {
    if (!present(id)) missing.push(id);
  }
  return { ok: missing.length === 0, missing: [...new Set(missing)], errors };
}
