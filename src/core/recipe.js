/**
 * Recipe + craft — runtime mirror of contracts/recipe.schema.json (TC-03).
 */
const ID_RE = /^[a-z][a-z0-9-]{0,63}$/;
const STATIONS = new Set(['alembic', 'mortar', 'field-kit']);
const ALLOWED_KEYS = new Set(['id', 'name', 'inputs', 'output', 'station']);
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

function validateItemStack(stack, label, errors) {
  if (!isObj(stack)) {
    errors.push(`${label} must be an object`);
    return;
  }
  if (typeof stack.itemId !== 'string' || !stack.itemId) {
    errors.push(`${label}.itemId required`);
  }
  if (!(Number.isInteger(stack.count) && stack.count >= 1)) {
    errors.push(`${label}.count must be an integer >= 1`);
  }
}

/** Validate a recipe document. Returns { ok, errors }. Never throws. */
export function validateRecipe(def) {
  const errors = [];
  if (!isObj(def)) return { ok: false, errors: ['recipe must be a JSON object'] };
  for (const k of Object.keys(def)) {
    if (!ALLOWED_KEYS.has(k)) errors.push(`unknown field "${k}"`);
  }
  if (typeof def.id !== 'string' || !ID_RE.test(def.id)) {
    errors.push('id must match ^[a-z][a-z0-9-]{0,63}$');
  }
  if (def.name !== undefined) {
    if (typeof def.name !== 'string' || def.name.length > 120) errors.push('name must be string <= 120');
  }
  if (!Array.isArray(def.inputs)) {
    errors.push('inputs must be a non-empty array');
  } else if (def.inputs.length < 1) {
    // TC-03: empty ingredients is a typed validation error
    errors.push('inputs must contain at least one ingredient (empty recipe cannot craft)');
  } else {
    def.inputs.forEach((inp, i) => validateItemStack(inp, `inputs[${i}]`, errors));
  }
  validateItemStack(def.output, 'output', errors);
  if (def.station !== undefined && !STATIONS.has(def.station)) {
    errors.push('station must be alembic|mortar|field-kit');
  }
  return { ok: errors.length === 0, errors };
}

/**
 * Attempt a craft against an inventory map { itemId: count }.
 * @returns {{ ok: boolean, errors: string[], inventory?: Record<string, number>, crafted?: object }}
 */
export function craft(recipe, inventory) {
  const shape = validateRecipe(recipe);
  if (!shape.ok) {
    return { ok: false, errors: shape.errors, crafted: null };
  }
  if (!isObj(inventory)) {
    return { ok: false, errors: ['inventory must be an object'], crafted: null };
  }
  const next = { ...inventory };
  for (const inp of recipe.inputs) {
    const have = Number(next[inp.itemId] || 0);
    if (have < inp.count) {
      return {
        ok: false,
        errors: [`insufficient ${inp.itemId}: need ${inp.count}, have ${have}`],
        crafted: null,
      };
    }
  }
  for (const inp of recipe.inputs) {
    next[inp.itemId] = Number(next[inp.itemId] || 0) - inp.count;
    if (next[inp.itemId] === 0) delete next[inp.itemId];
  }
  const outId = recipe.output.itemId;
  next[outId] = Number(next[outId] || 0) + recipe.output.count;
  return {
    ok: true,
    errors: [],
    inventory: next,
    crafted: { itemId: outId, count: recipe.output.count },
  };
}
