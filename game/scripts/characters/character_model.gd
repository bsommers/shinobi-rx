extends Node3D
## Rigged character visual (Meshy GLB): instantiates the model scene, merges extra clips from animation-library
## GLBs (walk, run, ...) into its AnimationPlayer, and picks a clip from the locomotion state each frame.
## The parent player's "Model" node is yawed by player_controller.gd; Meshy models face +Z while yaw 0 faces -Z,
## so the instance is turned half a turn.

## Clip per locomotion state (locomotion_core.gd states); unknown states fall back to "idle".
const STATE_CLIP: Dictionary = {
	"idle": "idle", "land": "idle", "stagger": "idle",
	"walk": "walk", "wade": "walk",
	"run": "run", "sprint": "run", "slide": "run", "dodge": "run",
	"jump": "run", "fall": "run", "launched": "run", "swim": "walk",
}

@export var model_scene: PackedScene
## Clip name -> AnimationLibrary (each Meshy GLB holds one clip).
@export var clip_libraries: Dictionary = {}
## Clip name -> clip found in the model scene itself (e.g. {"idle": ""} = its first clip).
@export var model_clips: Array[String] = ["idle"]

var anim: AnimationPlayer
var current: String = ""
var _clip_anim: Dictionary = {}  # clip name -> "library/animation" name to play


func _ready() -> void:
	if model_scene == null:
		return
	var inst: Node3D = model_scene.instantiate()
	inst.name = "Mesh"
	inst.rotation.y = PI
	add_child(inst)
	for n: Node in inst.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var found: Array[Node] = inst.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return
	anim = found[0]
	var own: PackedStringArray = anim.get_animation_list()
	if not own.is_empty() and not model_clips.is_empty():
		_clip_anim[model_clips[0]] = own[0]
	for clip: String in clip_libraries:
		var lib: AnimationLibrary = clip_libraries[clip]
		if lib == null or lib.get_animation_list().is_empty():
			continue
		var lib_name: StringName = StringName("clip_" + clip)
		if not anim.has_animation_library(lib_name):
			anim.add_animation_library(lib_name, lib)
		_clip_anim[clip] = "%s/%s" % [lib_name, lib.get_animation_list()[0]]
	for full: String in _clip_anim.values():
		var a: Animation = anim.get_animation(full)
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
	play_clip("idle")


func has_clip(clip: String) -> bool:
	return _clip_anim.has(clip)


func play_clip(clip: String, speed: float = 1.0) -> void:
	if anim == null or not _clip_anim.has(clip):
		return
	anim.speed_scale = speed
	if clip == current:
		return
	current = clip
	anim.play(_clip_anim[clip], 0.2)


## Called by the owner every frame with player_controller.output.
func drive(output: Dictionary) -> void:
	var st: String = str(output.get("locomotionState", "idle"))
	var clip: String = STATE_CLIP.get(st, "idle")
	var speed: float = 1.0
	if st == "sprint":
		speed = 1.3
	elif st in ["jump", "fall", "launched"]:
		speed = 0.4
	play_clip(clip, speed)
