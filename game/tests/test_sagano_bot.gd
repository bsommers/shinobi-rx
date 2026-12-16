extends "res://tests/test_base.gd"
## TC-02 companion: Sagano bot clears with night-lotus >= goal; level scene loads.

const SaganoBot: GDScript = preload("res://scripts/mission/sagano_bot.gd")
const LevelLoader: GDScript = preload("res://scripts/level/level_loader.gd")


func test_sagano_bot_clears_seed_1() -> void:
	var root: String = ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir()
	var mission: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("data/missions/sagano.json"))) as Dictionary
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("data/recipes/scout-tonic.json"))) as Dictionary
	var r: Dictionary = SaganoBot.run(mission, recipe, 1, "neo")
	check(str(r.status) == "cleared", "expected cleared, got %s" % [r])
	check(int(r.nightLotus) >= int(r.lotusGoal), "lotus below goal")


func test_sagano_level_loads() -> void:
	var level: Node3D = LevelLoader.new()
	tree.root.add_child(level)
	var err: Error = level.load_file("res://data/levels/sagano-bamboo.json")
	check(err == OK, "level load error %s" % err)
	check(level.spawns.has("player"), "player spawn missing")
	check(level.triggers.has("lotus-zone"), "lotus trigger missing")
	level.queue_free()
	await tree.process_frame
