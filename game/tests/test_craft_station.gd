extends "res://tests/test_base.gd"
## TC-03 companion: empty recipe inputs reject; valid scout-tonic crafts.

const CraftStation: GDScript = preload("res://scripts/hub/craft_station.gd")


func test_empty_inputs_reject() -> void:
	var empty := {"id": "broken", "inputs": [], "output": {"itemId": "x", "count": 1}}
	var v: Dictionary = CraftStation.validate_recipe(empty)
	check(v.ok == false, "empty inputs must fail validate")
	var c: Dictionary = CraftStation.craft(empty, {"spirit-water": 9})
	check(c.ok == false, "must not craft")


func test_scout_tonic_crafts() -> void:
	var path: String = ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir().path_join("data/recipes/scout-tonic.json")
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	var c: Dictionary = CraftStation.craft(recipe, {"spirit-water": 1, "bamboo-fiber": 1})
	check(c.ok == true, "craft failed: %s" % [c.errors])
	check(int(c.crafted.get("count", 0)) == 1, "crafted count")
