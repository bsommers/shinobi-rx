/**
 * Deterministic Scout → synthesize → infiltrate → gather → deliver loop for Sagano (Task 3).
 * Headless / botplay-friendly: same seed + same mission/recipe → byte-identical summary (TC-05).
 */
import { validateMission } from '../core/mission.js';
import { validateRecipe, craft } from '../core/recipe.js';
import { getCastMember } from '../core/cast.js';

/** Mulberry32 — small deterministic PRNG from a 32-bit seed. */
export function mulberry32(seed) {
  let t = seed >>> 0;
  return () => {
    t += 0x6d2b79f5;
    let r = Math.imul(t ^ (t >>> 15), 1 | t);
    r ^= r + Math.imul(r ^ (r >>> 7), 61 | r);
    return ((r ^ (r >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * Run the MVP vertical slice.
 * @param {object} opts
 * @param {object} opts.mission - data/missions/sagano.json
 * @param {object} opts.cast - data/cast.json
 * @param {object} opts.recipe - hub recipe (e.g. scout-tonic)
 * @param {number} opts.seed
 * @param {string} [opts.castId='neo']
 * @param {number} [opts.lotusGoal] - override gather count (default from mission gather objective)
 */
export function runSaganoLoop(opts) {
  const {
    mission,
    cast,
    recipe,
    seed = 1,
    castId = 'neo',
  } = opts;

  const log = [];
  const push = (phase, detail = {}) => {
    log.push({ phase, ...detail });
  };

  const mv = validateMission(mission, cast);
  if (!mv.ok) {
    return summary({
      status: 'rejected',
      seed,
      castId,
      missionId: mission?.id,
      nightLotus: 0,
      lotusGoal: 0,
      inventory: {},
      log,
      errors: mv.errors,
    });
  }
  if (!getCastMember(cast, castId)) {
    return summary({
      status: 'rejected',
      seed,
      castId,
      missionId: mission.id,
      nightLotus: 0,
      lotusGoal: 0,
      inventory: {},
      log,
      errors: [`unknown castId "${castId}"`],
    });
  }

  const gatherObj = (mission.objectives || []).find((o) => o.kind === 'gather' && o.target === 'night-lotus');
  const lotusGoal = Number(opts.lotusGoal ?? gatherObj?.count ?? 3);

  const rng = mulberry32(seed >>> 0);
  let inventory = { 'spirit-water': 1 }; // hub grants base reagent after scout

  // 1) Scout hub
  push('scout', { hub: 'wholesome-fort' });
  inventory = { ...inventory, 'bamboo-fiber': 1 };

  // 2) Synthesize prep tonic at hub (TC-03 covered separately; here recipe is valid)
  const crafted = craft(recipe, inventory);
  if (!crafted.ok) {
    push('synthesize', { ok: false, errors: crafted.errors });
    return summary({
      status: 'failed',
      seed,
      castId,
      missionId: mission.id,
      nightLotus: 0,
      lotusGoal,
      inventory,
      log,
      errors: crafted.errors,
    });
  }
  inventory = crafted.inventory;
  push('synthesize', { ok: true, crafted: crafted.crafted });

  // 3) Infiltrate bamboo sea (bot always finds a path; seed only jitters scout encounters)
  const scoutEncounters = Math.floor(rng() * 3); // 0..2 — flavor only, never fails MVP bot
  push('infiltrate', { levelId: mission.levelId, scoutEncounters });

  // 4) Harvest Night-Lotus (deterministic count = goal + floor(rng*2) but we clamp report to gathered)
  const bonus = Math.floor(rng() * 2); // 0 or 1
  const nightLotus = lotusGoal + bonus;
  inventory = {
    ...inventory,
    'night-lotus': Number(inventory['night-lotus'] || 0) + nightLotus,
  };
  push('gather', { target: 'night-lotus', count: nightLotus, goal: lotusGoal });

  // 5) Deliver to Wholesome Fort
  push('deliver', { target: 'wholesome-fort', nightLotus });

  const cleared = nightLotus >= lotusGoal;
  return summary({
    status: cleared ? 'cleared' : 'failed',
    seed,
    castId,
    missionId: mission.id,
    nightLotus,
    lotusGoal,
    inventory,
    log,
    errors: cleared ? [] : [`night-lotus ${nightLotus} < goal ${lotusGoal}`],
  });
}

function summary(s) {
  // Stable key order for TC-05 byte-identical JSON.stringify
  return {
    status: s.status,
    seed: s.seed,
    castId: s.castId,
    missionId: s.missionId ?? null,
    nightLotus: s.nightLotus,
    lotusGoal: s.lotusGoal,
    inventory: sortInventory(s.inventory || {}),
    log: s.log || [],
    errors: s.errors || [],
  };
}

function sortInventory(inv) {
  const out = {};
  for (const k of Object.keys(inv).sort()) out[k] = inv[k];
  return out;
}

/** Stable JSON for botplay / TC-05. */
export function summaryJson(result) {
  return `${JSON.stringify(result)}\n`;
}

export function validateRecipeForHub(recipe) {
  return validateRecipe(recipe);
}
