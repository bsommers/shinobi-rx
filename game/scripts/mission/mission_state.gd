extends RefCounted
## Player-facing Sagano mission rules: gather fiber, craft Scout Tonic, gather Night-Lotus, deliver.
## Pure state (no nodes) so the rules are tested headless; sagano_scene.gd drives it from gameplay events.

const CraftStation: GDScript = preload("res://scripts/hub/craft_station.gd")

var phase: String = "playing"
var inventory: Dictionary = {"spirit-water": 1}
var lotus_goal: int = 3
var last_message: String = ""
var _recipe: Dictionary


func _init(recipe: Dictionary, goal: int = 3) -> void:
	_recipe = recipe
	lotus_goal = goal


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
