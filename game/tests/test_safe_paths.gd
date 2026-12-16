extends "res://tests/test_base.gd"
## TC-07 companion: SafePaths rejects traversal levelIds; accepts sagano-bamboo.

const SafePathsScript: GDScript = preload("res://scripts/core/safe_paths.gd")


func test_rejects_traversal_level_ids() -> void:
	for bad in ["../secret", "../../etc/passwd", "/etc/passwd", "a/b", "..", ".", ""]:
		check(SafePathsScript.mission_level_rel(bad) == "", "reject %s" % bad)
		var r: Dictionary = SafePathsScript.resolve_mission_level_path("/tmp/levels", bad)
		check(r.ok == false, "resolve reject %s" % bad)


func test_accepts_sagano_bamboo() -> void:
	check(SafePathsScript.mission_level_rel("sagano-bamboo") == "sagano-bamboo.json", "rel")
	var root: String = ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir().path_join("data/levels")
	var r: Dictionary = SafePathsScript.resolve_mission_level_path(root, "sagano-bamboo")
	check(r.ok == true, str(r.get("error", "ok")))
	check(FileAccess.file_exists(r.path), "level file exists")
