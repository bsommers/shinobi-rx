extends "res://tests/test_base.gd"
## TI-01: title screen passes the AssetGate, builds a Play button, and is the project's main scene.


func test_title_builds() -> void:
	var t: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	tree.root.add_child(t)
	await tree.process_frame
	check(t.play_button != null and t.play_button.text.begins_with("Play"), "play button built")
	check(InputMap.has_action("interact") and InputMap.has_action("restart"), "mission actions registered")
	check(ResourceLoader.exists(t.MISSION_SCENE), "mission scene exists")
	t.start()  # not the current scene: must be a no-op, not a scene change
	await tree.process_frame
	check(is_instance_valid(t) and t.is_inside_tree(), "start() outside current scene is a no-op")
	t.queue_free()
	await tree.process_frame


func test_main_scene_is_title() -> void:
	check(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/title.tscn", "main_scene is title.tscn")
