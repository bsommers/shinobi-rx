extends Node3D
## Playable mission (Sagano, Castle courtyard, ...): reads data/missions/<id>.json, loads its level via SafePaths
## (TC-07) + LevelLoader, spawns the player, camera, pickups, alembic and guards from level spawns, and drives
## MissionState + HUD from gameplay events. The mission id comes from `mission_id`, then `selected_mission`
## (set by the title screen), then `-- --mission=<id>`, then DEFAULT_MISSION.

const SafePathsScript: GDScript = preload("res://scripts/core/safe_paths.gd")
const UnlockReader: GDScript = preload("res://scripts/core/unlock_reader.gd")
const MissionState: GDScript = preload("res://scripts/mission/mission_state.gd")
const Guard: GDScript = preload("res://scripts/mission/guard.gd")
const Pickup: GDScript = preload("res://scripts/mission/pickup.gd")
const Hud: GDScript = preload("res://scripts/mission/hud.gd")
const PropFit: GDScript = preload("res://scripts/props/prop_fit.gd")
const LookApply: GDScript = preload("res://scripts/look/look_apply.gd")
const CameraZoom: GDScript = preload("res://scripts/mission/camera_zoom.gd")
const LOOK_DIR := "res://data/look/"
const DEFAULT_MISSION := "sagano"
## Playable missions in title-screen order; each has data/missions/<id>.json.
const MISSIONS: PackedStringArray = ["sagano", "castle"]
const TITLE_SCENE := "res://scenes/title.tscn"
## Rigged player model (Meshy, from assets/library/shinobi.neo.reference); replaces the capsule placeholder.
const PLAYER_MODEL_SCENE := "res://scenes/characters/neo.tscn"
const FALL_Y := -10.0

## Set by the title screen; "" means use `-- --mission=<id>` or the default.
static var selected_mission: String = ""

var mission_id: String = ""
var mission: Dictionary = {}
var state: RefCounted
var player: CharacterBody3D
var player_model: Node3D
var rig: Node3D
var hud: CanvasLayer
var guards: Array[Node3D] = []
var pickups: Array[Area3D] = []
var alembic: Area3D
var paused: bool = false
var unlock_dir_override: Variant = null
var unlock_report: Dictionary = {}
## Piece id -> fitted prop model node (pieces whose greybox mesh was swapped for a Meshy prop).
var props: Dictionary = {}
## The level's look/v1 lighting (empty when the level has no look file) and the lantern lights it added.
var look: Dictionary = {}
var lamps: Array[OmniLight3D] = []
## Camera follow distance the player picked (mouse wheel, -/= keys, D-pad); `zoom_m` eases toward it.
var zoom_target_m: float = CameraZoom.DEFAULT_M
var zoom_m: float = CameraZoom.DEFAULT_M


static func ensure_actions() -> void:
	var defs: Dictionary = {
		"interact": [_key(KEY_E), _btn(JOY_BUTTON_X)],
		"restart": [_key(KEY_R), _btn(JOY_BUTTON_START)],
		"pause": [_key(KEY_ESCAPE), _btn(JOY_BUTTON_BACK)],
		"confirm": [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _btn(JOY_BUTTON_A)],
		"zoom_in": [_wheel(MOUSE_BUTTON_WHEEL_UP), _key(KEY_EQUAL), _key(KEY_KP_ADD), _btn(JOY_BUTTON_DPAD_UP)],
		"zoom_out": [_wheel(MOUSE_BUTTON_WHEEL_DOWN), _key(KEY_MINUS), _key(KEY_KP_SUBTRACT), _btn(JOY_BUTTON_DPAD_DOWN)],
	}
	for action: String in defs:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for ev: InputEvent in defs[action]:
			InputMap.action_add_event(action, ev)


static func _wheel(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


## The title screen picks the next mission through this (a preloaded script const cannot be assigned through).
static func select(id: String) -> void:
	selected_mission = id


## Mission id from `-- --mission=<id>` on the command line, or "".
static func cmdline_mission() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			return a.trim_prefix("--mission=")
	return ""


## Reads res://data/<dir>/<id>.json after the id passes the safe path rules (TC-07); {} when rejected or missing.
static func read_data(dir: String, id: String) -> Dictionary:
	var rel: String = SafePathsScript.mission_level_rel(id)
	if rel.is_empty():
		push_error("Mission: %s id %s rejected by safe path rules" % [dir, id])
		return {}
	var f := FileAccess.open("res://data/%s/%s" % [dir, rel], FileAccess.READ)
	if f == null:
		push_error("Mission: cannot open data/%s/%s" % [dir, rel])
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## The mission's gather objective as {target, count}.
static func gather_objective(m: Dictionary) -> Dictionary:
	for o: Dictionary in m.get("objectives", []):
		if str(o.get("kind", "")) == "gather":
			return {"target": str(o.get("target", "")), "count": int(o.get("count", 1))}
	return {"target": "", "count": 0}


func _ready() -> void:
	ensure_actions()
	for candidate: String in [selected_mission, cmdline_mission(), DEFAULT_MISSION]:
		if mission_id.is_empty():
			mission_id = candidate
	mission = read_data("missions", mission_id)
	if mission.is_empty():
		return
	var level_id: String = str(mission.get("levelId", ""))
	var rel: String = SafePathsScript.mission_level_rel(level_id)
	if rel.is_empty():
		push_error("Mission: levelId rejected by safe path rules")
		return
	var level: Node = $Level
	var err: Error = level.load_file("res://data/levels/%s" % rel)
	if err != OK:
		push_error("Mission: failed to load level (%s)" % error_string(err))
		return
	var recipe: Dictionary = read_data("recipes", str(mission.get("recipeId", "")))
	if recipe.is_empty():
		return
	_dress_level(level)
	_dress_environment(level_id, level)
	var goal: Dictionary = gather_objective(mission)
	state = MissionState.new(recipe, goal.count, goal.target)
	var udir: String = str(unlock_dir_override) if unlock_dir_override != null else UnlockReader.default_unlock_dir()
	if not udir.is_empty():
		unlock_report = UnlockReader.consume_dir(udir)
		state.apply_unlock_state(unlock_report.state)
	else:
		unlock_report = {"applied": PackedStringArray(), "skipped": [], "state": UnlockReader.empty_state()}
	_spawn_player(level)
	for m: Node3D in level.spawns_of("pickup") + level.spawns_of("station"):
		var p: Area3D = Pickup.from_spawn(m)
		p.target = player
		add_child(p)
		if p.station == "alembic":
			alembic = p
			p.touched.connect(func(_n: Area3D) -> void: _refresh())
		else:
			pickups.append(p)
			p.touched.connect(_on_pickup)
	for m: Node3D in level.spawns_of("guard"):
		var g: Node3D = Guard.from_spawn(m)
		g.target = player
		g.spotted.connect(_on_spotted)
		add_child(g)
		guards.append(g)
	level.trigger_entered.connect(_on_trigger)
	hud = Hud.new()
	add_child(hud)
	hud.pause_toggle_requested.connect(toggle_pause)
	hud.resume_requested.connect(func() -> void: set_paused(false))
	hud.restart_requested.connect(restart_mission)
	hud.title_requested.connect(return_to_title)
	hud.quit_requested.connect(quit_game)
	_refresh()
	hud.flash("%s. Gather the %s. Don't get seen." % [str(mission.get("title", "")), MissionState.title_case(state.reagent)])
	print("MISSION_READY id=%s pickups=%d guards=%d goal=%d" % [mission_id, pickups.size(), guards.size(), state.reagent_goal])


## Greybox colours by piece id prefix, plus a visible beacon on the extraction trigger.
func _dress_level(level: Node) -> void:
	var palette: Dictionary = {
		"grove-floor": Color(0.22, 0.3, 0.2),
		"bamboo-clump": Color(0.35, 0.6, 0.25),
		"wall": Color(0.3, 0.22, 0.16),
		"bamboo-ridge": Color(0.45, 0.45, 0.42),
		"lotus-bank": Color(0.3, 0.38, 0.45),
		"courtyard-floor": Color(0.36, 0.34, 0.3),
		"castle-wall": Color(0.42, 0.4, 0.38),
		"keep": Color(0.18, 0.16, 0.2),
		"storehouse": Color(0.46, 0.3, 0.2),
		"garden-bed": Color(0.2, 0.32, 0.22),
		"stone-lantern": Color(0.55, 0.55, 0.52),
	}
	for id: String in level.pieces:
		for prefix: String in palette:
			if id.begins_with(prefix):
				for c: Node in level.pieces[id].get_children():
					if c is MeshInstance3D:
						var m := StandardMaterial3D.new()
						m.albedo_color = palette[prefix]
						(c as MeshInstance3D).material_override = m
	for id: String in level.pieces:
		for prefix: String in PropFit.PIECE_PROPS:
			if id.begins_with(prefix):
				_swap_prop(level.pieces[id], PropFit.PIECE_PROPS[prefix], id)
	var ex: Node3D = level.triggers.get("extract-zone")
	if ex != null:
		var beacon := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.4
		cm.bottom_radius = 1.4
		cm.height = 6.0
		beacon.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.3, 0.9, 1.0, 0.25)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beacon.material_override = bm
		beacon.position = ex.position + Vector3(0, 2.5, 0)
		beacon.name = "ExtractBeacon"
		add_child(beacon)


## Hides a greybox piece's box mesh and puts a Meshy prop stretched to the same box in its place (collision unchanged).
func _swap_prop(piece: Node3D, prop: String, id: String) -> void:
	var box: MeshInstance3D = null
	for c: Node in piece.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			box = c
	if box == null:
		return
	var model: Node3D = PropFit.load_prop(prop)
	if model == null:
		return
	var fitted: Node3D = PropFit.fit_box(model, (box.mesh as BoxMesh).size)
	fitted.transform = box.transform * fitted.transform
	PropFit.cast_shadows(fitted)
	box.visible = false
	piece.add_child(fitted)
	props[id] = fitted


## Per-level lighting from game/data/look/<level-id>.json (look/v1): look_apply.gd keys (ambient, volumetric fog,
## glow, tonemap, SSAO) plus this game's sky, depth_fog, moon (the Sun light) and lamp (a warm light in every
## stone lantern). Colours come from the asset library looks. A level without a look file keeps mission.tscn's values.
func _dress_environment(level_id: String, level: Node) -> void:
	var path: String = LOOK_DIR + level_id + ".json"
	if not FileAccess.file_exists(path):
		return
	look = LookApply.load_look(path)
	if look.is_empty():
		return
	var we: WorldEnvironment = get_node_or_null("Environment")
	if we != null and we.environment != null:
		var env: Environment = we.environment.duplicate(true)
		LookApply.apply_look(env, look)
		var sky: Dictionary = look.get("sky", {})
		var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
		sky_mat.sky_top_color = LookApply._col(sky.get("top"), sky_mat.sky_top_color)
		sky_mat.sky_horizon_color = LookApply._col(sky.get("horizon"), sky_mat.sky_horizon_color)
		sky_mat.ground_horizon_color = LookApply._col(sky.get("ground_horizon"), sky_mat.ground_horizon_color)
		sky_mat.ground_bottom_color = LookApply._col(sky.get("ground_bottom"), sky_mat.ground_bottom_color)
		var fog: Dictionary = look.get("depth_fog", {})
		env.fog_light_color = LookApply._col(fog.get("color"), env.fog_light_color)
		env.fog_density = float(fog.get("density", env.fog_density))
		we.environment = env
	var moon: Dictionary = look.get("moon", {})
	var sun: DirectionalLight3D = get_node_or_null("Sun")
	if sun != null and not moon.is_empty():
		sun.light_color = LookApply._col(moon.get("color"), sun.light_color)
		sun.light_energy = float(moon.get("energy", sun.light_energy))
	_add_lamps(level)


## A warm OmniLight inside every stone lantern prop (pieces with ids "stone-lantern-*").
func _add_lamps(level: Node) -> void:
	var lamp: Dictionary = look.get("lamp", {})
	if lamp.is_empty():
		return
	for id: String in level.pieces:
		if not id.begins_with("stone-lantern"):
			continue
		var piece: Node3D = level.pieces[id]
		var l := OmniLight3D.new()
		l.name = "Lamp"
		l.light_color = LookApply._col(lamp.get("color"), Color(1, 0.75, 0.4))
		l.light_energy = float(lamp.get("energy", 2.0))
		l.omni_range = float(lamp.get("range", 6.0))
		l.light_volumetric_fog_energy = float(lamp.get("volumetric_fog_energy", 1.0))
		l.shadow_enabled = false
		# Piece origin is the box centre; y_offset lifts the light up to the lantern's fire box.
		l.position = Vector3(0, float(lamp.get("y_offset", 0.5)), 0)
		piece.add_child(l)
		lamps.append(l)


func _spawn_player(level: Node) -> void:
	player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.name = "Player"
	player.camera_rig_path = NodePath("../CameraRig")
	player.position = level.spawn_position("player")
	var model_root: Node3D = player.get_node("Model")
	if ResourceLoader.exists(PLAYER_MODEL_SCENE):
		for c: Node in model_root.get_children():
			(c as Node3D).visible = false
		player_model = (load(PLAYER_MODEL_SCENE) as PackedScene).instantiate()
		model_root.add_child(player_model)
	add_child(player)
	rig = (load("res://scenes/camera_rig.tscn") as PackedScene).instantiate()
	rig.name = "CameraRig"
	rig.target_path = NodePath("../Player")
	add_child(rig)


func interact() -> void:
	if state == null or state.phase != "playing":
		return
	if alembic != null and alembic.target_inside:
		state.craft()
		hud.flash(state.last_message)
	_refresh()


func _on_pickup(p: Area3D) -> void:
	if state.pickup(p.item):
		pickups.erase(p)
		p.queue_free()
		hud.flash(state.last_message)
	_refresh()


func _on_trigger(_id: String, event: String, body: Node3D) -> void:
	if body != player or event != "deliver":
		return
	var r: Dictionary = state.deliver()
	if r.ok:
		_end("MISSION COMPLETE", "%s · press R to play again" % state.last_message)
	else:
		hud.flash(r.reason)
	_refresh()


func _on_spotted(_g: Node3D) -> void:
	if state.phase != "playing":
		return
	state.catch_player()
	_end("SPOTTED", "A guard saw you · press R to retry")


func toggle_pause() -> void:
	if state == null or state.phase != "playing":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	set_paused(not paused)


func set_paused(flag: bool) -> void:
	if flag and (state == null or state.phase != "playing"):
		return
	paused = flag
	if is_inside_tree():
		get_tree().paused = flag
	if hud != null:
		hud.set_paused(flag)
	if flag:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif DisplayServer.get_name() != "headless" and rig != null and rig.capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func restart_mission() -> void:
	set_paused(false)
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().reload_current_scene()


func return_to_title() -> void:
	set_paused(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(TITLE_SCENE)


func quit_game() -> void:
	set_paused(false)
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().quit()


func _exit_tree() -> void:
	if paused and is_inside_tree():
		get_tree().paused = false
	paused = false


func _end(title: String, sub: String) -> void:
	if paused:
		set_paused(false)
	for g: Node3D in guards:
		g.active = false
	player.input_override = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_banner(title, sub)
	_refresh()


func _refresh() -> void:
	if hud == null:
		return
	var alert: float = 0.0
	for g: Node3D in guards:
		alert = maxf(alert, g.alert)
	hud.refresh(state, alert)
	if state.phase == "playing" and alembic != null and alembic.target_inside:
		hud.prompt.text = "Press E to craft %s" % state.product_name if state.count(state.product) < 1 else "Alembic (%s ready)" % state.product_name
	elif state.phase == "playing":
		hud.prompt.text = ""


func _process(delta: float) -> void:
	if state == null:
		return
	_apply_zoom(delta)
	if player_model != null and not paused:
		player_model.drive(player.output)
	if state.phase == "playing" and player.global_position.y < FALL_Y:
		state.fall()
		_end("YOU FELL", "You fell · press R to retry")
	_refresh()


## Steps the camera zoom by `notches` (positive = farther). Ignored while paused.
func zoom(notches: int) -> void:
	if paused:
		return
	zoom_target_m = CameraZoom.step(zoom_target_m, notches)


func _apply_zoom(delta: float) -> void:
	if rig == null or rig.core == null:
		return
	zoom_m = CameraZoom.ease_to(zoom_m, zoom_target_m, delta)
	rig.core.cfg.follow.distance = zoom_m


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		zoom(-1)
	elif event.is_action_pressed("zoom_out"):
		zoom(1)
	elif event.is_action_pressed("interact") and not paused:
		interact()
	elif event.is_action_pressed("restart"):
		restart_mission()
