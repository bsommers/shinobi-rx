extends RefCounted
## Fits Meshy prop models (installed from the asset library: game/assets/library/model.prop-<name>/<name>.glb) to level
## greybox pieces and pickup slots.
## Collision stays the greybox box: the model is only the visual, stretched per axis to the box so what you see
## is what blocks sight and movement. A model whose long horizontal axis disagrees with the box's is turned 90 deg.

const PROP_DIR := "res://assets/library/"

## Level piece id prefix -> prop model name.
const PIECE_PROPS: Dictionary = {
	"bamboo-clump": "bamboo_clump",
	"stone-lantern": "stone_lantern",
	"storehouse": "storehouse",
	"keep": "keep",
}

## Pickup item or station id -> [prop model name, size of its fitted box (uniform scale keeps proportions)].
const PICKUP_PROPS: Dictionary = {
	"night-lotus": ["night_lotus", 0.7],
	"moon-orchid": ["moon_orchid", 0.8],
	"alembic": ["alembic", 1.4],
}


static func prop_path(prop: String) -> String:
	return "%smodel.prop-%s/%s.glb" % [PROP_DIR, prop.replace("_", "-"), prop]


static func load_prop(prop: String) -> Node3D:
	var path: String = prop_path(prop)
	if not ResourceLoader.exists(path):
		return null
	return (load(path) as PackedScene).instantiate()


## Merged local AABB of every mesh under `root` (in root's space).
static func mesh_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf: Transform3D = Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != root:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var box: AABB = xf * mi.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


## Wraps `model` in a pivot stretched per axis so its AABB fills a box of `size` centered on the origin.
static func fit_box(model: Node3D, size: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Prop"
	var turn := Node3D.new()
	turn.add_child(model)
	pivot.add_child(turn)
	var a: AABB = mesh_aabb(model)
	if a.size.x <= 0.0 or a.size.y <= 0.0 or a.size.z <= 0.0:
		return pivot
	var ext: Vector3 = a.size
	if (ext.x > ext.z * 1.2 and size.z > size.x * 1.2) or (ext.z > ext.x * 1.2 and size.x > size.z * 1.2):
		turn.rotation.y = PI / 2.0
		ext = Vector3(ext.z, ext.y, ext.x)
	var c: Vector3 = a.get_center()
	model.position = -c
	pivot.scale = Vector3(size.x / ext.x, size.y / ext.y, size.z / ext.z)
	return pivot


## Uniform fit: the largest dimension becomes `extent`, base sits at y = 0.
static func fit_uniform(model: Node3D, extent: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Prop"
	pivot.add_child(model)
	var a: AABB = mesh_aabb(model)
	var m: float = maxf(a.size.x, maxf(a.size.y, a.size.z))
	if m <= 0.0:
		return pivot
	var c: Vector3 = a.get_center()
	model.position = Vector3(-c.x, -a.position.y, -c.z)
	pivot.scale = Vector3.ONE * (extent / m)
	return pivot


static func cast_shadows(root: Node) -> void:
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
