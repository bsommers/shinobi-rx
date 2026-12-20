extends "res://tests/test_base.gd"
## SG-01..06 + CG-01..03: the playable mission scene (Sagano by default, Castle courtyard) under real physics (teleport-driven, guards frozen where noted).


func _scene(mission_id: String = "sagano") -> Node3D:
	var s: Node3D = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	s.mission_id = mission_id
	tree.root.add_child(s)
	return s


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func _go(s: Node3D, pos: Vector3) -> void:
	s.player.global_position = pos
	s.player.velocity = Vector3.ZERO
	await _frames(6)


func _freeze_guards(s: Node3D) -> void:
	for g: Node3D in s.guards:
		g.active = false


func _done(s: Node3D) -> void:
	s.queue_free()
	await tree.process_frame


func test_scene_builds() -> void:
	var s: Node3D = _scene()
	await _frames(10)
	check(s.player != null and s.player.global_position.distance_to(Vector3(0, 0.1, 12)) < 1.0, "player at spawn: %s" % s.player.global_position)
	check(s.pickups.size() == 4, "1 fiber + 3 lotus pickups: %d" % s.pickups.size())
	check(s.alembic != null, "alembic built")
	check(s.guards.size() == 2, "2 guards: %d" % s.guards.size())
	check(s.hud != null and s.state.reagent_goal == 3, "hud + goal 3")
	check(s.state.phase == "playing", "playing at start")
	await _done(s)


func test_full_loop_wins() -> void:
	var s: Node3D = _scene()
	_freeze_guards(s)
	await _frames(5)
	await _go(s, Vector3(3, 0.1, 9.5))
	check(s.state.count("bamboo-fiber") == 1, "fiber picked: %s" % s.state.inventory)
	await _go(s, Vector3(-4, 0.1, 9.5))
	check(s.alembic.target_inside, "inside alembic area")
	check("craft" in s.hud.prompt.text.to_lower(), "craft prompt shown: %s" % s.hud.prompt.text)
	s.interact()
	check(s.state.count("scout-tonic") == 1, "tonic crafted: %s" % s.state.inventory)
	for p: Vector3 in [Vector3(6, 0.5, 6), Vector3(-15, 0.1, -3), Vector3(14, 0.1, -8)]:
		await _go(s, p)
	check(s.state.count("night-lotus") == 3, "3 lotus: %s" % s.state.inventory)
	await _go(s, Vector3(0, 0.1, -14))
	check(s.state.phase == "won", "won: %s" % s.state.phase)
	check(s.hud.banner.visible and "COMPLETE" in s.hud.banner_title.text, "win banner")
	check(s.hud.banner_restart_button.visible and s.hud.banner_title_button.visible, "banner buttons visible")
	await _done(s)


func _lone_guard(s: Node3D) -> Node3D:
	_freeze_guards(s)
	var g: Node3D = s.guards[0]
	g.speed = 0.0
	g.active = true
	g.global_position = Vector3(-3, 0, -3)
	g.rotation.y = PI  # faces +Z
	return g


func test_exposed_player_is_caught() -> void:
	var s: Node3D = _scene()
	await _frames(3)
	var g: Node3D = _lone_guard(s)
	await _go(s, Vector3(-3, 0.1, 1))
	await _frames(90)
	check(g.sees_target or s.state.phase == "caught", "guard sees exposed player")
	check(s.state.phase == "caught", "caught within 1.5 s: %s alert=%s" % [s.state.phase, g.alert])
	check(s.hud.banner.visible and "SPOTTED" in s.hud.banner_title.text, "spotted banner")
	await _done(s)


func test_cover_hides_player() -> void:
	var s: Node3D = _scene()
	await _frames(3)
	var g: Node3D = _lone_guard(s)
	await _go(s, Vector3(-3, 0.1, 4.5))
	await _frames(120)
	check(not g.sees_target, "bamboo clump blocks sight")
	check(s.state.phase == "playing", "not caught behind cover: alert=%s" % g.alert)
	await _done(s)


func test_early_extract_then_deliver() -> void:
	var s: Node3D = _scene()
	_freeze_guards(s)
	await _frames(3)
	await _go(s, Vector3(0, 0.1, -14))
	check(s.state.phase == "playing", "early extract does not win")
	check("tonic" in s.hud.message.text.to_lower(), "tells the player why: %s" % s.hud.message.text)
	await _go(s, Vector3(0, 0.1, 8))
	s.state.pickup("bamboo-fiber")
	s.state.craft()
	for i in 3:
		s.state.pickup("night-lotus")
	await _go(s, Vector3(0, 0.1, -14))
	check(s.state.phase == "won", "second extract visit wins: %s" % s.state.phase)
	await _done(s)


func test_falling_fails() -> void:
	var s: Node3D = _scene()
	_freeze_guards(s)
	await _frames(3)
	await _go(s, Vector3(0, -20, 0))
	await tree.process_frame
	check(s.state.phase == "fell", "fell: %s" % s.state.phase)
	await _done(s)


func test_pause_and_resume_freezes_guard() -> void:
	var s: Node3D = _scene()
	await _frames(3)
	var g: Node3D = _lone_guard(s)
	await _go(s, Vector3(-3, 0.1, 1))
	var alert_before: float = g.alert
	s.set_paused(true)
	check(s.paused and tree.paused, "paused state set")
	check(s.hud.pause_panel.visible, "pause panel visible")
	await _frames(30)
	check(g.alert == alert_before, "guard frozen while paused: %s -> %s" % [alert_before, g.alert])
	s.set_paused(false)
	check(not s.paused and not tree.paused, "resumed")
	check(not s.hud.pause_panel.visible, "pause panel hidden")
	s.set_paused(true)
	await _done(s)
	check(not tree.paused, "exit_tree clears leaked pause")


func test_unlock_hud_display_and_empty() -> void:
	var fixtures: String = ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir().path_join("test/fixtures/unlocks")
	var s: Node3D = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	s.unlock_dir_override = fixtures
	tree.root.add_child(s)
	await _frames(4)
	check(s.hud.unlocks_label.visible, "unlocks label visible with fixture")
	check("high-bay-bulk-aisle.cleared.neo" in s.hud.unlocks_label.text, "fixture key shown: %s" % s.hud.unlocks_label.text)
	await _done(s)
	var s2: Node3D = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	s2.unlock_dir_override = ""
	tree.root.add_child(s2)
	await _frames(4)
	check(not s2.hud.unlocks_label.visible, "unlocks label hidden when empty")
	await _done(s2)


func test_castle_builds() -> void:
	var s: Node3D = _scene("castle")
	await _frames(10)
	check(s.mission_id == "castle" and s.mission.get("levelId") == "castle-courtyard", "castle mission loaded: %s" % s.mission_id)
	check(s.player.global_position.distance_to(Vector3(0, 0.1, 16)) < 1.0, "player at castle spawn: %s" % s.player.global_position)
	check(s.pickups.size() == 5, "1 moss + 4 orchid pickups: %d" % s.pickups.size())
	check(s.alembic != null and s.guards.size() == 3, "alembic + 3 guards: %d" % s.guards.size())
	check(s.state.reagent == "moon-orchid" and s.state.reagent_goal == 4, "goal 4 moon-orchid")
	check(s.state.product == "shade-draught" and "iron moss" in s.state.objective(), "shade draught recipe: %s" % s.state.objective())
	await _done(s)


func test_castle_full_loop_wins() -> void:
	var s: Node3D = _scene("castle")
	_freeze_guards(s)
	await _frames(5)
	await _go(s, Vector3(-12, 0.1, 14))
	check(s.state.count("iron-moss") == 1, "moss picked: %s" % s.state.inventory)
	await _go(s, Vector3(6, 0.1, 15))
	check("shade draught" in s.hud.prompt.text.to_lower(), "craft prompt names the draught: %s" % s.hud.prompt.text)
	s.interact()
	check(s.state.count("shade-draught") == 1, "draught crafted: %s" % s.state.inventory)
	await _go(s, Vector3(12, 0.1, -16))
	check(s.state.phase == "playing" and "moon-orchid 0/4" in s.hud.message.text.to_lower(), "early extract needs orchids: %s" % s.hud.message.text)
	for p: Vector3 in [Vector3(0, 0.5, 8), Vector3(-17, 0.1, -4), Vector3(18, 0.1, 10), Vector3(-6, 0.1, -15)]:
		await _go(s, p)
	check(s.state.count("moon-orchid") == 4, "4 orchids: %s" % s.state.inventory)
	await _go(s, Vector3(12, 0.1, -16))
	check(s.state.phase == "won", "castle won: %s" % s.state.phase)
	await _done(s)


func test_castle_keep_blocks_sight() -> void:
	var s: Node3D = _scene("castle")
	await _frames(3)
	_freeze_guards(s)
	var g: Node3D = s.guards[0]
	g.speed = 0.0
	g.active = true
	g.global_position = Vector3(0, 0, -10)
	g.rotation.y = PI  # faces +Z, toward the keep
	await _go(s, Vector3(0, 0.1, -2.4))  # 7.6 m away, inside range, keep in between
	await _frames(90)
	check(not g.sees_target and s.state.phase == "playing", "keep hides the player: alert=%s" % g.alert)
	await _done(s)
