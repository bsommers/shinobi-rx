extends RefCounted
## Player-facing Sagano mission rules: gather fiber, craft Scout Tonic, gather Night-Lotus, deliver.
## Pure state (no nodes) so the rules are tested headless; sagano_scene.gd drives it from gameplay events.

const CraftStation: GDScript = preload("res://scripts/hub/craft_station.gd")

var phase: String = "playing"
var inventory: Dictionary = {"spirit-water": 1}
var unlocks: Dictionary = {}
var bonus_slots: int = 0
var lotus_goal: int = 3
var last_message: String = ""
var _recipe: Dictionary


func _init(recipe: Dictionary, goal: int = 3) -> void:
	_recipe = recipe
	lotus_goal = goal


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
	if count("scout-tonic") < 1:
		reason = "Craft a Scout Tonic first"
	elif count("night-lotus") < lotus_goal:
		reason = "Need Night-Lotus %d/%d" % [count("night-lotus"), lotus_goal]
	if reason != "":
		last_message = reason
		return {"ok": false, "reason": reason}
	phase = "won"
	last_message = "Delivered %d Night-Lotus" % count("night-lotus")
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
			return "Fell out of the grove"
	if count("scout-tonic") < 1 and count("bamboo-fiber") < 1:
		return "Find bamboo fiber"
	if count("scout-tonic") < 1:
		return "Craft a Scout Tonic at the alembic (E)"
	if count("night-lotus") < lotus_goal:
		return "Gather night-lotus %d/%d" % [count("night-lotus"), lotus_goal]
	return "Deliver the lotus to the extraction point"
