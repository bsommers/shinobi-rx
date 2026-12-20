extends RefCounted
## Player-facing mission rules: find the recipe's ingredient, craft it at the alembic, gather the reagent, deliver.
## Pure state (no nodes) so the rules are tested headless; mission_scene.gd drives it from gameplay events.
## The recipe and the reagent come from the mission JSON (recipeId + the gather objective).

const CraftStation: GDScript = preload("res://scripts/hub/craft_station.gd")
const STARTING_INVENTORY: Dictionary = {"spirit-water": 1}

var phase: String = "playing"
var inventory: Dictionary = STARTING_INVENTORY.duplicate()
var unlocks: Dictionary = {}
var bonus_slots: int = 0
var reagent: String = "night-lotus"
var reagent_goal: int = 3
var product: String = ""
var product_name: String = ""
var ingredient: String = ""
var last_message: String = ""
var _recipe: Dictionary


func _init(recipe: Dictionary, goal: int = 3, reagent_id: String = "night-lotus") -> void:
	_recipe = recipe
	reagent_goal = goal
	reagent = reagent_id
	var out: Dictionary = recipe.get("output", {})
	product = str(out.get("itemId", ""))
	product_name = str(recipe.get("name", product))
	for inp: Dictionary in recipe.get("inputs", []):
		var id: String = str(inp.get("itemId", ""))
		if not STARTING_INVENTORY.has(id):
			ingredient = id
			break


## "night-lotus" -> "Night-Lotus"
static func title_case(item_id: String) -> String:
	var parts: PackedStringArray = []
	for w: String in item_id.split("-"):
		parts.append(w.capitalize())
	return "-".join(parts)


func apply_unlock_state(unlock_state: Dictionary) -> void:
	var raw_unlocks: Variant = unlock_state.get("unlocks")
	if typeof(raw_unlocks) == TYPE_DICTIONARY:
		var u: Dictionary = raw_unlocks
		for k: String in u.keys():
			unlocks[k] = u[k]
	bonus_slots += int(unlock_state.get("slots", 0))
	var raw_inv: Variant = unlock_state.get("inventory")
	if typeof(raw_inv) == TYPE_DICTIONARY:
		var inv: Dictionary = raw_inv
		for item_id: String in inv.keys():
			var amt: int = int(inv[item_id])
			if amt > 0:
				inventory[item_id] = count(item_id) + amt


func unlock_summary() -> String:
	if unlocks.is_empty() and bonus_slots <= 0:
		return ""
	var parts: PackedStringArray = []
	if not unlocks.is_empty():
		var keys: Array = unlocks.keys()
		keys.sort()
		var shown: PackedStringArray = []
		var limit: int = mini(keys.size(), 2)
		for i in range(limit):
			shown.append(str(keys[i]))
		var key_text: String = ", ".join(shown)
		if keys.size() > 2:
			key_text += " +%d more" % (keys.size() - 2)
		parts.append("Pallet Unlocks (%d): %s" % [keys.size(), key_text])
	if bonus_slots > 0:
		var suffix: String = "s" if bonus_slots != 1 else ""
		parts.append("+%d slot%s" % [bonus_slots, suffix])
	return " · ".join(parts)


func count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


func pickup(item_id: String) -> bool:
	if phase != "playing":
		return false
	inventory[item_id] = count(item_id) + 1
	last_message = "Picked up %s" % item_id
	return true


func craft() -> Dictionary:
	if phase != "playing":
		return {"ok": false, "errors": PackedStringArray(["mission over"])}
	var r: Dictionary = CraftStation.craft(_recipe, inventory)
	if r.ok:
		inventory = r.inventory
		last_message = "Crafted %s" % r.crafted.itemId
	else:
		last_message = "Cannot craft: " + ", ".join(r.errors)
	return r


func deliver() -> Dictionary:
	if phase != "playing":
		return {"ok": false, "reason": "mission over"}
	var reason := ""
	if count(product) < 1:
		reason = "Craft a %s first" % product_name
	elif count(reagent) < reagent_goal:
		reason = "Need %s %d/%d" % [title_case(reagent), count(reagent), reagent_goal]
	if reason != "":
		last_message = reason
		return {"ok": false, "reason": reason}
	phase = "won"
	last_message = "Delivered %d %s" % [count(reagent), title_case(reagent)]
	return {"ok": true, "reason": ""}


func catch_player() -> void:
	if phase == "playing":
		phase = "caught"


func fall() -> void:
	if phase == "playing":
		phase = "fell"


func objective() -> String:
	match phase:
		"won":
			return "Mission complete"
		"caught":
			return "Spotted by a guard"
		"fell":
			return "You fell"
	if count(product) < 1 and count(ingredient) < 1:
		return "Find %s" % ingredient.replace("-", " ")
	if count(product) < 1:
		return "Craft a %s at the alembic (E)" % product_name
	if count(reagent) < reagent_goal:
		return "Gather %s %d/%d" % [reagent, count(reagent), reagent_goal]
	return "Deliver the %s to the extraction point" % reagent.replace("-", " ")
