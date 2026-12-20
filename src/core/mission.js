/**
 * Mission loader — runtime mirror of contracts/mission.schema.json, plus cast id binding (TC-04).
 * Unknown allowedCast ids fail validation so the mission must not start.
 * levelId must be a safe single-segment id (TC-07 path traversal).
 */
import { missionLevelRel } from './paths.js';

const ID_RE = /^[a-z][a-z0-9-]{0,63}$/;
const CAST_ID_RE = /^[a-z][a-z0-9-]{0,31}$/;
const OBJ_KINDS = new Set(['gather', 'infiltrate', 'rescue', 'deliver', 'synthesize', 'eliminate']);
const ALLOWED_KEYS = new Set(['id', 'title', 'levelId', 'recipeId', 'allowedCast', 'objectives', 'rewards']);
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

/** Schema-shaped validation only (no cast roster). */
export function validateMissionShape(def) {
  const errors = [];
  if (!isObj(def)) return { ok: false, errors: ['mission must be a JSON object'] };
  for (const k of Object.keys(def)) {
    if (!ALLOWED_KEYS.has(k)) errors.push(`unknown field "${k}"`);
  }
  if (typeof def.id !== 'string' || !ID_RE.test(def.id)) {
    errors.push('id must match ^[a-z][a-z0-9-]{0,63}$');
  }
  if (typeof def.title !== 'string' || !def.title || def.title.length > 120) {
    errors.push('title must be a non-empty string <= 120 chars');
  }
  if (typeof def.levelId !== 'string' || !def.levelId) {
    errors.push('levelId must be a non-empty string');
  } else if (missionLevelRel(def.levelId) == null) {
    errors.push('levelId failed safe path rules (must be a single safe segment; no traversal)');
  }
  if (def.recipeId !== undefined && (typeof def.recipeId !== 'string' || !ID_RE.test(def.recipeId))) {
    errors.push('recipeId must match ^[a-z][a-z0-9-]{0,63}$');
  }
  if (def.allowedCast !== undefined) {
    if (!Array.isArray(def.allowedCast)) errors.push('allowedCast must be an array');
    else {
      def.allowedCast.forEach((id, i) => {
        if (typeof id !== 'string' || !CAST_ID_RE.test(id)) {
          errors.push(`allowedCast[${i}] must match ^[a-z][a-z0-9-]{0,31}$`);
        }
      });
    }
  }
  if (!Array.isArray(def.objectives) || def.objectives.length < 1) {
    errors.push('objectives must be a non-empty array');
  } else {
    def.objectives.forEach((o, i) => {
      if (!isObj(o)) { errors.push(`objectives[${i}] must be an object`); return; }
      if (typeof o.id !== 'string' || !o.id) errors.push(`objectives[${i}].id required`);
      if (!OBJ_KINDS.has(o.kind)) errors.push(`objectives[${i}].kind invalid`);
      if (typeof o.target !== 'string' || !o.target) errors.push(`objectives[${i}].target required`);
      if (o.count !== undefined && !(Number.isInteger(o.count) && o.count >= 1)) {
        errors.push(`objectives[${i}].count must be an integer >= 1`);
      }
    });
  }
  if (def.rewards !== undefined) {
    if (!Array.isArray(def.rewards)) errors.push('rewards must be an array');
    else {
      def.rewards.forEach((r, i) => {
        if (!isObj(r)) { errors.push(`rewards[${i}] must be an object`); return; }
        if (typeof r.itemId !== 'string' || !r.itemId) errors.push(`rewards[${i}].itemId required`);
        if (!(Number.isInteger(r.count) && r.count >= 1)) errors.push(`rewards[${i}].count must be integer >= 1`);
      });
    }
  }
  return { ok: errors.length === 0, errors };
}

/**
 * Full mission validate: shape + every allowedCast id must exist in the cast roster (TC-04).
 * @param {object} def mission JSON
 * @param {object} cast cast roster (data/cast.json shape)
 * @returns {{ ok: boolean, errors: string[], canStart: boolean }}
 */
export function validateMission(def, cast) {
  const shape = validateMissionShape(def);
  const errors = [...shape.errors];
  const known = new Set((cast?.members || []).map((m) => m.id));
  if (Array.isArray(def?.allowedCast)) {
    def.allowedCast.forEach((id, i) => {
      if (typeof id === 'string' && CAST_ID_RE.test(id) && !known.has(id)) {
        errors.push(`allowedCast[${i}] unknown character id "${id}" — do not start`);
      }
    });
  }
  const ok = errors.length === 0;
  return { ok, errors, canStart: ok };
}
