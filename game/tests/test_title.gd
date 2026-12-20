extends "res://tests/test_base.gd"
## TI-01: title screen passes the AssetGate, builds a Play button per mission, and is the project's main scene.


func test_title_builds() -> void:
	var t: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	t.unlock_dir_override = ""
	tree.root.add_child(t)
	await tree.process_frame
	check(t.play_button != null and t.play_button.text.begins_with("Play"), "play button built")
	check(InputMap.has_action("interact") and InputMap.has_action("restart") and InputMap.has_action("pause"), "mission actions registered")
	check(ResourceLoader.exists(t.MISSION_SCENE), "mission scene exists")
	check(t.mission_buttons.has("sagano") and t.mission_buttons.has("castle"), "one button per mission: %s" % [t.mission_buttons.keys()])
	check("Castle" in t.mission_buttons["castle"].text, "castle button titled: %s" % t.mission_buttons["castle"].text)
	check(not t.unlocks_label.visible, "unlocks label hidden when empty")
	t.start()  # not the current scene: must be a no-op, not a scene change
	await tree.process_frame
	check(is_instance_valid(t) and t.is_inside_tree(), "start() outside current scene is a no-op")
	t.queue_free()
	await tree.process_frame


func test_title_shows_unlocks_from_fixture() -> void:
	var fixtures: String = ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir().path_join("test/fixtures/unlocks")
	var t: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	t.unlock_dir_override = fixtures
	tree.root.add_child(t)
	await tree.process_frame
	check(t.unlocks_label.visible, "unlocks label visible")
	check("high-bay-bulk-aisle.cleared.neo" in t.unlocks_label.text, "fixture unlock key shown: %s" % t.unlocks_label.text)
	t.queue_free()
	await tree.process_frame


func test_main_scene_is_title() -> void:
	check(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/title.tscn", "main_scene is title.tscn")
