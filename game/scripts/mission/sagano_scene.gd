extends Node3D
## Loads Sagano bamboo level via SafePaths (TC-07) then LevelLoader.
const SafePathsScript: GDScript = preload("res://scripts/core/safe_paths.gd")
const LEVEL_ID := "sagano-bamboo"


func _ready() -> void:
	var rel: String = SafePathsScript.mission_level_rel(LEVEL_ID)
	if rel.is_empty():
		push_error("Sagano: levelId rejected by safe path rules")
		return
	var level: Node = $Level
	var err: Error = level.load_file("res://data/levels/%s" % rel)
	if err != OK:
		push_error("Sagano: failed to load level (%s)" % error_string(err))
