/**
 * Cross-progression unlock records — runtime mirror of contracts/cross-progression.schema.json.
 * Pallet Runner keeps the same rules in its own src/core/cross-progression.js (the writer side); if the
 * two drift, the schema file wins.
 */
export const UNLOCK_KINDS = Object.freeze(['potion', 'weapon-skin', 'inventory-slot', 'cosmetic']);
const KIND_SET = new Set(UNLOCK_KINDS);
export const UNLOCK_KEY_RE = /^[a-z][a-z0-9._-]{0,63}$/;
const ALLOWED_KEYS = new Set(['sourceGame', 'key', 'kind', 'payload', 'earnedAt']);
const SOURCE_GAME = 'pallet-runner';

const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

/** Validate an unlock record. Returns { ok, errors }. Never throws. */
export function validateUnlock(record) {
  const errors = [];
  if (!isObj(record)) return { ok: false, errors: ['unlock must be a JSON object'] };
  for (const k of Object.keys(record)) if (!ALLOWED_KEYS.has(k)) errors.push(`unknown unlock field "${k}"`);
  if (record.sourceGame !== SOURCE_GAME) {
    errors.push(`unlock.sourceGame must be "${SOURCE_GAME}" (got ${JSON.stringify(record.sourceGame)})`);
  }
  if (typeof record.key !== 'string' || !UNLOCK_KEY_RE.test(record.key)) {
    errors.push('unlock.key must match ^[a-z][a-z0-9._-]{0,63}$');
  }
  if (!KIND_SET.has(record.kind)) errors.push(`unlock.kind "${record.kind}" is not one of ${UNLOCK_KINDS.join('|')}`);
  if (record.payload !== undefined && !isObj(record.payload)) errors.push('unlock.payload must be an object');
  if (record.earnedAt !== undefined && !(typeof record.earnedAt === 'string' && record.earnedAt.length <= 40)) {
    errors.push('unlock.earnedAt must be a string of at most 40 characters');
  }
  return { ok: errors.length === 0, errors };
}
