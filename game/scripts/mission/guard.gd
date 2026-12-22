extends Node3D
## Patrolling guard: walks its route back and forth, sees the target inside a view cone with a clear ray,
## fills an alert meter while it sees them and emits `spotted` once when the meter is full.

const GV: GDScript = preload("res://scripts/mission/guard_vision.gd")
const EYE_HEIGHT := 1.6
const TARGET_HEIGHT := 1.2
## Rigged samurai model (Meshy, from assets/library/look.shogun-samurai-armor); capsule fallback if missing.
const MODEL_SCENE := "res://scenes/characters/samurai.tscn"

signal spotted(guard: Node3D)

var route: Array[Vector3] = []
var speed: float = 2.0
var range_m: float = 9.0
var fov_deg: float = 80.0
var fill_s: float = 0.8
var decay_per_s: float = 0.5
var target: CollisionObject3D
var active: bool = true
var alert: float = 0.0
var sees_target: bool = false
var _leg: int = 1
var _fired: bool = false
var _cone_mat: StandardMaterial3D
var model: Node3D  # character_model.gd instance, or null with the capsule fallback


static func from_spawn(m: Node3D) -> Node3D:
	var g: Node3D = (load("res://scripts/mission/guard.gd") as GDScript).new()
	g.name = String(m.name)
	for p: Array in m.get_meta("route", []):
		g.route.append(Vector3(float(p[0]), 0.0, float(p[1])))
	g.speed = float(m.get_meta("speed", 2.0))
	# Optional per-guard sight tuning from the level spawn (defaults above when absent).
	g.range_m = float(m.get_meta("sightRange", g.range_m))
	g.fov_deg = float(m.get_meta("sightFov", g.fov_deg))
	g.fill_s = float(m.get_meta("alertFill", g.fill_s))
	g.position = g.route[0] if not g.route.is_empty() else m.position
	return g


func _ready() -> void:
	if ResourceLoader.exists(MODEL_SCENE):
		model = (load(MODEL_SCENE) as PackedScene).instantiate()
		model.name = "Model"
		add_child(model)
	else:
		_add_capsule()
	_add_cone()
	if route.size() >= 2:
		_face(route[1] - position)
	_tint()


func _add_capsule() -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.8
	body.mesh = cap
	body.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.15, 0.12)
	body.material_override = mat
	add_child(body)
	var visor := MeshInstance3D.new()
	var vb := BoxMesh.new()
	vb.size = Vector3(0.5, 0.15, 0.2)
	visor.mesh = vb
	visor.position = Vector3(0, EYE_HEIGHT, -0.35)
	add_child(visor)


func _add_cone() -> void:
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = range_m * tan(deg_to_rad(fov_deg) * 0.5)
	cm.height = range_m
	cm.radial_segments = 24
	cone.mesh = cm
	# Cylinder apex is +Y; +90 deg about X puts the apex at the guard (+Z end) and opens it toward -Z.
	# The Z scale (mesh-local, applied before rotation) flattens it into a ground fan.
	cone.rotation.x = PI / 2.0
	cone.position = Vector3(0, 0.15, -range_m * 0.5)
	cone.scale = Vector3(1, 1, 0.02)
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material_override = _cone_mat
	add_child(cone)


func forward() -> Vector3:
	return -global_transform.basis.z


func _face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.001:
		rotation.y = atan2(-dir.x, -dir.z)


func _physics_process(delta: float) -> void:
	var moving: bool = active and route.size() >= 2 and speed > 0.0
	if model != null:
		model.play_clip("walk" if moving else "idle", clampf(speed / 1.6, 0.6, 1.6))
	if not active:
		return
	if moving:
		var goal: Vector3 = route[_leg]
		var to: Vector3 = goal - position
		to.y = 0.0
		var step: float = speed * delta
		if to.length() <= step:
			position = Vector3(goal.x, position.y, goal.z)
			_leg = (_leg + 1) % route.size()
			_face(route[_leg] - position)
		else:
			position += to.normalized() * step
			_face(to)
	sees_target = _can_see()
	alert = GV.step_alert(alert, sees_target, delta, fill_s, decay_per_s)
	_tint()
	if alert >= 1.0 and not _fired:
		_fired = true
		spotted.emit(self)


func _can_see() -> bool:
	if target == null or not is_inside_tree():
		return false
	var eye: Vector3 = global_position + Vector3(0, EYE_HEIGHT, 0)
	var aim: Vector3 = target.global_position + Vector3(0, TARGET_HEIGHT, 0)
	if not GV.in_cone(eye, forward(), aim, range_m, fov_deg):
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, aim)
	q.exclude = [target.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _tint() -> void:
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(1.0, 0.9 - 0.7 * alert, 0.2, 0.18 + 0.3 * alert)
