extends RefCounted
## Hub alembic craft — mirrors src/core/recipe.js (TC-03 empty inputs reject).


static func validate_recipe(recipe: Dictionary) -> Dictionary:
	var errors: PackedStringArray = []
	if str(recipe.get("id", "")) == "":
		errors.append("id required")
	var inputs: Variant = recipe.get("inputs", null)
	if typeof(inputs) != TYPE_ARRAY:
		errors.append("inputs must be a non-empty array")
	elif inputs.is_empty():
		errors.append("inputs must contain at least one ingredient (empty recipe cannot craft)")
	else:
		for inp in inputs:
			if str(inp.get("itemId", "")) == "":
				errors.append("input itemId required")
			if int(inp.get("count", 0)) < 1:
				errors.append("input count must be >= 1")
	var output: Variant = recipe.get("output", {})
	if typeof(output) != TYPE_DICTIONARY or str(output.get("itemId", "")) == "":
		errors.append("output.itemId required")
	elif int(output.get("count", 0)) < 1:
		errors.append("output.count must be >= 1")
	return {"ok": errors.is_empty(), "errors": errors}


static func craft(recipe: Dictionary, inventory: Dictionary) -> Dictionary:
	var shape := validate_recipe(recipe)
	if not shape.ok:
		return {"ok": false, "errors": shape.errors, "crafted": {}, "inventory": inventory.duplicate()}
	var next := inventory.duplicate()
	for inp in recipe.inputs:
		var item_id := str(inp.itemId)
		var need := int(inp.count)
		var have := int(next.get(item_id, 0))
		if have < need:
			return {
				"ok": false,
				"errors": PackedStringArray(["insufficient %s: need %d, have %d" % [item_id, need, have]]),
				"crafted": {},
				"inventory": inventory.duplicate(),
			}
	for inp in recipe.inputs:
		var item_id := str(inp.itemId)
		next[item_id] = int(next.get(item_id, 0)) - int(inp.count)
		if int(next[item_id]) <= 0:
			next.erase(item_id)
	var out_id := str(recipe.output.itemId)
	var out_count := int(recipe.output.count)
	next[out_id] = int(next.get(out_id, 0)) + out_count
	return {
		"ok": true,
		"errors": PackedStringArray(),
		"crafted": {"itemId": out_id, "count": out_count},
		"inventory": next,
	}
