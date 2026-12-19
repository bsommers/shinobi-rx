/**
 * Consume Pallet Runner unlock drops (`<dir>/<key>.json`) into Shinobi runtime state (plan.md Task 5).
 *
 * State: { inventory: { itemId: count }, unlocks: { key: record }, slots: number }
 *   - cosmetic / weapon-skin: recorded under unlocks only (never mixed into the craft reagent map)
 *   - potion: recorded; payload { itemId, count } (both or neither) is granted into inventory
 *   - inventory-slot: recorded; slots += 1
 * Grants happen once per key. A later record for a known key replaces the stored record (last-write-wins,
 * matching the writer) but does not grant again.
 *
 * The filesystem is a seam ({ readdir(dir), readFile(path), size?(path) }); the Node adapter lives in
 * unlock-reader-node.js. File names are untrusted: only `<key>.json` names whose key passes the unlock
 * key grammar are ever joined to `dir` and read.
 */
import { validateUnlock, UNLOCK_KEY_RE } from './cross-progression.js';

export const MAX_UNLOCK_FILES = 256;
export const MAX_UNLOCK_BYTES = 16384;
const ITEM_ID_RE = /^[a-z][a-z0-9-]{0,63}$/;
const MAX_GRANT = 99;

const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

export function emptyUnlockState() {
  return { inventory: {}, unlocks: {}, slots: 0 };
}

/** `<key>.json` → key, or null when the name is not a safe unlock drop file name. */
export function unlockKeyFromFileName(name) {
  if (typeof name !== 'string' || !name.endsWith('.json')) return null;
  const key = name.slice(0, -'.json'.length);
  return UNLOCK_KEY_RE.test(key) ? key : null;
}

function potionGrant(payload) {
  if (!isObj(payload) || (payload.itemId === undefined && payload.count === undefined)) return { grant: null, errors: [] };
  const errors = [];
  if (typeof payload.itemId !== 'string' || !ITEM_ID_RE.test(payload.itemId)) {
    errors.push('potion payload.itemId must match ^[a-z][a-z0-9-]{0,63}$');
  }
  if (!(Number.isInteger(payload.count) && payload.count >= 1 && payload.count <= MAX_GRANT)) {
    errors.push(`potion payload.count must be an integer 1..${MAX_GRANT}`);
  }
  return errors.length ? { grant: null, errors } : { grant: { itemId: payload.itemId, count: payload.count }, errors };
}

/**
 * Apply one unlock record. Pure: returns { ok, errors, state } with a new state on success and the
 * caller's state untouched on failure.
 */
export function applyUnlock(state, record) {
  const v = validateUnlock(record);
  if (!v.ok) return { ok: false, errors: v.errors, state };
  const { grant, errors } = record.kind === 'potion' ? potionGrant(record.payload) : { grant: null, errors: [] };
  if (errors.length) return { ok: false, errors, state };

  const seen = Object.hasOwn(state.unlocks, record.key);
  const next = {
    inventory: { ...state.inventory },
    unlocks: { ...state.unlocks, [record.key]: record },
    slots: state.slots,
  };
  if (!seen) {
    if (grant) next.inventory[grant.itemId] = Number(next.inventory[grant.itemId] || 0) + grant.count;
    if (record.kind === 'inventory-slot') next.slots += 1;
  }
  return { ok: true, errors: [], state: next };
}

/** Apply records in order. Returns { state, applied: key[], skipped: { key, errors }[] }. */
export function applyUnlocks(state, records) {
  let s = state;
  const applied = [];
  const skipped = [];
  for (const record of records) {
    const r = applyUnlock(s, record);
    if (r.ok) {
      s = r.state;
      applied.push(record.key);
    } else {
      skipped.push({ key: isObj(record) ? record.key : undefined, errors: r.errors });
    }
  }
  return { state: s, applied, skipped };
}

const byteLength = (text) => new TextEncoder().encode(text).length;

/**
 * Read every `<key>.json` drop under `dir` via `fs`. Never throws.
 * Returns { records, skipped: { file, errors }[] }, records sorted by file name. A missing dir is empty.
 * Names not ending in `.json` are ignored; unsafe `.json` names are reported, never read.
 */
export function loadUnlocks(dir, fs) {
  let names;
  try {
    names = fs.readdir(dir);
  } catch (e) {
    if (e && (e.code === 'ENOENT' || e.code === 'ENOTDIR')) return { records: [], skipped: [] };
    return { records: [], skipped: [{ file: '.', errors: [`cannot list unlock dir: ${e.message}`] }] };
  }
  const base = String(dir).replace(/\/+$/, '');
  const records = [];
  const skipped = [];
  let taken = 0;
  for (const file of names.filter((n) => typeof n === 'string' && n.endsWith('.json')).sort()) {
    const key = unlockKeyFromFileName(file);
    if (!key) {
      skipped.push({ file, errors: ['unsafe unlock file name (rejected by safe path rules)'] });
      continue;
    }
    if (taken >= MAX_UNLOCK_FILES) {
      skipped.push({ file, errors: [`unlock file limit of ${MAX_UNLOCK_FILES} reached`] });
      continue;
    }
    taken++;
    const path = `${base}/${file}`;
    try {
      if (fs.size && fs.size(path) > MAX_UNLOCK_BYTES) {
        skipped.push({ file, errors: [`unlock file exceeds ${MAX_UNLOCK_BYTES} bytes`] });
        continue;
      }
      const text = fs.readFile(path);
      if (byteLength(text) > MAX_UNLOCK_BYTES) {
        skipped.push({ file, errors: [`unlock file exceeds ${MAX_UNLOCK_BYTES} bytes`] });
        continue;
      }
      const record = JSON.parse(text);
      const v = validateUnlock(record);
      if (!v.ok) {
        skipped.push({ file, errors: v.errors });
      } else if (record.key !== key) {
        skipped.push({ file, errors: [`unlock.key "${record.key}" does not match file name "${file}"`] });
      } else {
        records.push(record);
      }
    } catch (e) {
      skipped.push({ file, errors: [`cannot read unlock: ${e.message}`] });
    }
  }
  return { records, skipped };
}
