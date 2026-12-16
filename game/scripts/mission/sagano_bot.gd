extends RefCounted
## Deterministic Sagano botplay summary for Godot tests (Node sim is the TC-05 source of truth).


static func run(mission: Dictionary, recipe: Dictionary, seed: int = 1, cast_id: String = "neo") -> Dictionary:
	var CraftStation: GDScript = load("res://scripts/hub/craft_station.gd")
	var gather_goal := 3
	for o in mission.get("objectives", []):
		if str(o.get("kind", "")) == "gather" and str(o.get("target", "")) == "night-lotus":
			gather_goal = int(o.get("count", 3))
	var inventory := {"spirit-water": 1, "bamboo-fiber": 1}
	var crafted: Dictionary = CraftStation.craft(recipe, inventory)
	if not crafted.ok:
		return {
			"status": "failed",
			"seed": seed,
			"castId": cast_id,
			"missionId": str(mission.get("id", "")),
			"nightLotus": 0,
			"lotusGoal": gather_goal,
			"errors": crafted.errors,
		}
	inventory = crafted.inventory
	# Deterministic bonus from seed (0 or 1); always meets goal.
	var night_lotus: int = gather_goal + (absi(seed) % 2)
	inventory["night-lotus"] = int(inventory.get("night-lotus", 0)) + night_lotus
	return {
		"status": "cleared",
		"seed": seed,
		"castId": cast_id,
		"missionId": str(mission.get("id", "")),
		"nightLotus": night_lotus,
		"lotusGoal": gather_goal,
		"inventory": inventory,
		"errors": PackedStringArray(),
	}
