extends "res://tests/test_base.gd"
## SG-01..06 + CG-01..03: the playable mission scene (Sagano by default, Castle courtyard) under real physics (teleport-driven, guards frozen where noted).

const PropFit: GDScript = preload("res://scripts/props/prop_fit.gd")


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
	check(s.player_model != null and s.player_model.anim != null, "Neo model replaces the capsule")
	check(not (s.player.get_node("Model/Visual") as Node3D).visible, "capsule placeholder hidden")
	for clip: String in ["idle", "walk", "run"]:
		check(s.player_model.has_clip(clip), "Neo has %s clip" % clip)
	check(s.player_model.current == "idle", "idle at spawn: %s" % s.player_model.current)
	s.player_model.drive({"locomotionState": "walk"})
	check(s.player_model.current == "walk" and "walk" in s.player_model.anim.current_animation, "walk state plays walk: %s" % s.player_model.anim.current_animation)
	s.player_model.drive({"locomotionState": "sprint"})
	check(s.player_model.current == "run" and s.player_model.anim.speed_scale > 1.0, "sprint plays run faster")
	for g: Node3D in s.guards:
		check(g.model != null and g.model.anim != null, "%s is a samurai model" % g.name)
		check(g.model.has_clip("idle") and g.model.has_clip("walk"), "%s has idle + walk" % g.name)
	check(s.look.get("id", "") == "sagano-bamboo" and s.lamps.is_empty(), "sagano look loaded, no lanterns")
	for id: String in ["bamboo-clump-1", "bamboo-clump-9"]:
		_check_prop(s, id)
	check(s.alembic.has_model, "alembic is a prop model")
	for p: Area3D in s.pickups:
		if p.item == "night-lotus":
			check(p.has_model, "%s lotus is a prop model" % p.name)
	var walker: Node3D = s.guards[0]
	check(walker.model.current == "walk", "patrolling guard walks: %s" % walker.model.current)
	walker.active = false
	await _frames(2)
	check(walker.model.current == "idle", "stopped guard idles: %s" % walker.model.current)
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


func test_camera_zoom() -> void:
	var CZ: GDScript = load("res://scripts/mission/camera_zoom.gd")
	check(is_equal_approx(CZ.step(4.5, 1), 4.5 * CZ.RATIO), "one notch out")
	check(CZ.step(4.5, 50) == CZ.MAX_M and CZ.step(4.5, -50) == CZ.MIN_M, "clamped to [MIN_M, MAX_M]")
	check(CZ.ease_to(4.5, 9.0, 0.0) == 9.0, "dt 0 snaps")
	var e: float = CZ.ease_to(4.5, 9.0, 1.0 / 60.0)
	check(e > 4.5 and e < 9.0, "eases part way: %s" % e)
	var s: Node3D = _scene("castle")
	await _frames(3)
	check(is_equal_approx(s.rig.core.cfg.follow.distance, CZ.DEFAULT_M), "default distance")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	for i in 3:
		s._unhandled_input(wheel)
	check(is_equal_approx(s.zoom_target_m, CZ.step(CZ.DEFAULT_M, 3)), "wheel down zooms out: %s" % s.zoom_target_m)
	for i in 60:
		await tree.process_frame
	check(absf(s.rig.core.cfg.follow.distance - s.zoom_target_m) < 0.05, "rig distance reaches target: %s" % s.rig.core.cfg.follow.distance)
	s.set_paused(true)
	s.zoom(-5)
	check(is_equal_approx(s.zoom_target_m, CZ.step(CZ.DEFAULT_M, 3)), "zoom ignored while paused")
	s.set_paused(false)
	await _done(s)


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
	for id: String in ["keep", "storehouse-1", "storehouse-2", "stone-lantern-1", "stone-lantern-6"]:
		_check_prop(s, id)
	check(s.look.get("id", "") == "castle-courtyard", "castle look loaded: %s" % s.look.get("id", ""))
	var env: Environment = (s.get_node("Environment") as WorldEnvironment).environment
	check(env.volumetric_fog_enabled and env.glow_enabled and env.ssao_enabled, "castle look: volumetric fog, glow, SSAO")
	check(env.sky.sky_material.sky_top_color.is_equal_approx(Color.html("#0D1224")), "castle sky top from look")
	check((s.get_node("Sun") as DirectionalLight3D).light_color.is_equal_approx(Color.html("#9DB4D8")), "moonlight colour from look")
	check(s.lamps.size() == 6 and s.lamps[0].get_parent().name.begins_with("stone-lantern"), "a lamp in each of 6 stone lanterns: %d" % s.lamps.size())
	check(s.alembic.has_model, "alembic is a prop model")
	for p: Area3D in s.pickups:
		if p.item == "moon-orchid":
			check(p.has_model, "%s orchid is a prop model" % p.name)
	await _done(s)


## A swapped piece: greybox box hidden, prop visible, and the prop's world bounds stay close to the collision box.
func _check_prop(s: Node3D, id: String) -> void:
	check(s.props.has(id), "%s has a prop" % id)
	if not s.props.has(id):
		return
	var prop: Node3D = s.props[id]
	var piece: Node3D = prop.get_parent()
	var box: MeshInstance3D = null
	for c: Node in piece.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			box = c
	check(box != null and not box.visible, "%s greybox hidden" % id)
	if box == null:
		return
	var a: AABB = prop.global_transform * PropFit.mesh_aabb(prop)
	var want: Vector3 = (box.mesh as BoxMesh).size
	check(a.size.distance_to(want) < 0.05 * want.length() and a.get_center().distance_to(box.global_position) < 0.1, "%s fits its box: %s vs %s" % [id, a.size, want])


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


func test_castle_guard_sight_tuning() -> void:
	var GV: GDScript = load("res://scripts/mission/guard_vision.gd")
	var s: Node3D = _scene("castle")
	await _frames(3)
	for g: Node3D in s.guards:
		check(g.range_m == 7.0 and g.fov_deg == 60.0 and g.fill_s == 1.2, "%s uses castle sight: %s m %s deg %s s" % [g.name, g.range_m, g.fov_deg, g.fill_s])
	var yard: Node3D = s.guards.filter(func(g: Node3D) -> bool: return g.name == "guard-yard")[0]
	# The garden orchid must be out of the yard guard's cone at every point of its patrol, facing either way.
	var orchid := Vector3(0, 0.5 + 1.2, 8)
	for i in 15:
		var x: float = -7.0 + i
		for fwd: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
			check(not GV.in_cone(Vector3(x, 1.6, 2), fwd, orchid, yard.range_m, yard.fov_deg), "orchid hidden from yard guard at x=%s facing %s" % [x, fwd.x])
	await _done(s)
	var sg: Node3D = _scene()
	await _frames(3)
	check(sg.guards.all(func(g: Node3D) -> bool: return g.range_m == 9.0 and g.fov_deg == 80.0 and g.fill_s == 0.8), "Sagano guards keep the defaults")
	await _done(sg)


func test_castle_keep_blocks_sight() -> void:
	var s: Node3D = _scene("castle")
	await _frames(3)
	_freeze_guards(s)
	var g: Node3D = s.guards[0]
	g.speed = 0.0
	g.active = true
	g.global_position = Vector3(0, 0, -10)
	g.rotation.y = PI  # faces +Z, toward the keep
	g.range_m = 9.0  # long enough to reach the player, so only the keep can hide them
	await _go(s, Vector3(0, 0.1, -2.4))  # 7.6 m away, inside range, keep in between
	await _frames(90)
	check(not g.sees_target and s.state.phase == "playing", "keep hides the player: alert=%s" % g.alert)
	await _done(s)
