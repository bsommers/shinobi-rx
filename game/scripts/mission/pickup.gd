extends Area3D
## Collectible (ingredient or reagent, e.g. bamboo fiber, night-lotus) or interactable station (alembic), built from a level spawn.
## Pickups emit `touched` when the target body enters; stations track `target_inside` for the interact prompt.

signal touched(node: Area3D)

const PropFit: GDScript = preload("res://scripts/props/prop_fit.gd")

## Pickup look by item id: shape "box" (ingredient) or "orb" (reagent). Unknown items get a white orb.
const ITEM_LOOKS: Dictionary = {
	"night-lotus": {"shape": "orb", "color": Color(0.95, 0.45, 0.85), "glow": Color(0.9, 0.3, 0.8)},
	"bamboo-fiber": {"shape": "box", "color": Color(0.45, 0.8, 0.3), "glow": Color(0.2, 0.5, 0.1)},
	"moon-orchid": {"shape": "orb", "color": Color(0.75, 0.85, 1.0), "glow": Color(0.4, 0.6, 1.0)},
	"iron-moss": {"shape": "box", "color": Color(0.3, 0.45, 0.35), "glow": Color(0.1, 0.35, 0.2)},
}

var item: String = ""
var station: String = ""
var target: Node3D
var target_inside: bool = false
var _visual: Node3D
## True when a Meshy prop model replaced the placeholder shape.
var has_model: bool = false
var _t: float = 0.0


static func from_spawn(m: Node3D) -> Area3D:
	var a: Area3D = (load("res://scripts/mission/pickup.gd") as GDScript).new()
	a.name = String(m.name)
	a.item = String(m.get_meta("item", ""))
	a.station = String(m.get_meta("station", ""))
	a.position = m.position
	return a


func _ready() -> void:
	monitoring = true
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.8 if station != "" else 1.0
	cs.shape = sp
	cs.position.y = 0.6
	add_child(cs)
	_visual = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	if station != "":
		var c := CylinderMesh.new()
		c.top_radius = 0.35
		c.bottom_radius = 0.6
		c.height = 1.2
		_visual.mesh = c
		mat.albedo_color = Color(0.72, 0.45, 0.2)
		mat.metallic = 0.7
	elif ITEM_LOOKS.has(item) and ITEM_LOOKS[item].shape == "box":
		var b := BoxMesh.new()
		b.size = Vector3(0.6, 0.25, 0.25)
		_visual.mesh = b
	else:
		var sm := SphereMesh.new()
		sm.radius = 0.3
		sm.height = 0.4
		_visual.mesh = sm
	if station == "":
		var look: Dictionary = ITEM_LOOKS.get(item, {"color": Color(0.9, 0.9, 0.9), "glow": Color(0.5, 0.5, 0.5)})
		mat.albedo_color = look.color
		mat.emission_enabled = true
		mat.emission = look.glow
	(_visual as MeshInstance3D).material_override = mat
	_visual.position.y = 0.6
	var key: String = station if station != "" else item
	if PropFit.PICKUP_PROPS.has(key):
		var spec: Array = PropFit.PICKUP_PROPS[key]
		var model: Node3D = PropFit.load_prop(spec[0])
		if model != null:
			_visual.free()  # placeholder never entered the tree; free it or it leaks at exit
			_visual = PropFit.fit_uniform(model, float(spec[1]))
			PropFit.cast_shadows(_visual)
			# Floating pickups hover around y 0.6 like the orb; the station stands on the ground.
			_visual.position.y = 0.0 if station != "" else 0.35
			has_model = true
			if station == "":
				# Keep pickups readable at night: a soft light in the item's glow colour.
				var glow := OmniLight3D.new()
				glow.light_color = ITEM_LOOKS.get(item, {"glow": Color(0.5, 0.5, 0.5)}).glow
				glow.light_energy = 1.5
				glow.omni_range = 2.5
				glow.position.y = 0.9
				add_child(glow)
	add_child(_visual)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _process(delta: float) -> void:
	if station == "":
		_t += delta
		_visual.rotation.y = _t * 1.5
		_visual.position.y = (0.35 if has_model else 0.6) + sin(_t * 2.0) * 0.12


func _on_enter(body: Node3D) -> void:
	if body != target:
		return
	target_inside = true
	touched.emit(self)


func _on_exit(body: Node3D) -> void:
	if body == target:
		target_inside = false
