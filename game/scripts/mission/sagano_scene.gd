extends Node3D
## Playable Sagano mission: loads the level via SafePaths (TC-07) + LevelLoader, spawns the player, camera,
## pickups, alembic and guards from level spawns, and drives MissionState + HUD from gameplay events.

const SafePathsScript: GDScript = preload("res://scripts/core/safe_paths.gd")
const MissionState: GDScript = preload("res://scripts/mission/mission_state.gd")
const Guard: GDScript = preload("res://scripts/mission/guard.gd")
const Pickup: GDScript = preload("res://scripts/mission/pickup.gd")
const Hud: GDScript = preload("res://scripts/mission/hud.gd")
const LEVEL_ID := "sagano-bamboo"
const RECIPE_PATH := "res://data/recipes/scout-tonic.json"
const FALL_Y := -10.0

var state: RefCounted
var player: CharacterBody3D
var rig: Node3D
var hud: CanvasLayer
var guards: Array[Node3D] = []
var pickups: Array[Area3D] = []
var alembic: Area3D


static func ensure_actions() -> void:
	var defs: Dictionary = {
		"interact": [_key(KEY_E), _btn(JOY_BUTTON_X)],
		"restart": [_key(KEY_R), _btn(JOY_BUTTON_START)],
		"confirm": [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _btn(JOY_BUTTON_A)],
	}
	for action: String in defs:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for ev: InputEvent in defs[action]:
			InputMap.action_add_event(action, ev)


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _ready() -> void:
	ensure_actions()
	var rel: String = SafePathsScript.mission_level_rel(LEVEL_ID)
	if rel.is_empty():
		push_error("Sagano: levelId rejected by safe path rules")
		return
	var level: Node = $Level
	var err: Error = level.load_file("res://data/levels/%s" % rel)
	if err != OK:
		push_error("Sagano: failed to load level (%s)" % error_string(err))
		return
	var f := FileAccess.open(RECIPE_PATH, FileAccess.READ)
	if f == null:
		push_error("Sagano: cannot open %s" % RECIPE_PATH)
		return
	var recipe: Dictionary = JSON.parse_string(f.get_as_text())
	_dress_level(level)
	var lotus_spawns: Array = level.spawns_of("pickup").filter(func(m: Node3D) -> bool: return m.get_meta("item", "") == "night-lotus")
	state = MissionState.new(recipe, lotus_spawns.size())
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
	_refresh()
	hud.flash("Sneak in. Gather the Night-Lotus. Don't get seen.")
	print("SAGANO_READY pickups=%d guards=%d goal=%d" % [pickups.size(), guards.size(), state.lotus_goal])


## Greybox colours by piece id prefix, plus a visible beacon on the extraction trigger.
func _dress_level(level: Node) -> void:
	var palette: Dictionary = {
		"grove-floor": Color(0.22, 0.3, 0.2),
		"bamboo-clump": Color(0.35, 0.6, 0.25),
		"wall": Color(0.3, 0.22, 0.16),
		"bamboo-ridge": Color(0.45, 0.45, 0.42),
		"lotus-bank": Color(0.3, 0.38, 0.45),
	}
	for id: String in level.pieces:
		for prefix: String in palette:
			if id.begins_with(prefix):
				for c: Node in level.pieces[id].get_children():
					if c is MeshInstance3D:
						var m := StandardMaterial3D.new()
						m.albedo_color = palette[prefix]
						(c as MeshInstance3D).material_override = m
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


func _spawn_player(level: Node) -> void:
	player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.name = "Player"
	player.camera_rig_path = NodePath("../CameraRig")
	player.position = level.spawn_position("player")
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


func _end(title: String, sub: String) -> void:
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
		hud.prompt.text = "Press E to craft Scout Tonic" if state.count("scout-tonic") < 1 else "Alembic (tonic ready)"
	elif state.phase == "playing":
		hud.prompt.text = ""


func _process(_delta: float) -> void:
	if state == null:
		return
	if state.phase == "playing" and player.global_position.y < FALL_Y:
		state.fall()
		_end("LOST IN THE GROVE", "You fell · press R to retry")
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("restart") and is_inside_tree() and get_tree().current_scene == self:
		get_tree().reload_current_scene()
