extends "res://tests/test_base.gd"
## TC-04 companion: unknown allowedCast id fails validate / can_start.

const CastLoader: GDScript = preload("res://scripts/cast/cast_loader.gd")
const MissionLoader: GDScript = preload("res://scripts/cast/mission_loader.gd")


func test_unknown_cast_id_cannot_start() -> void:
	var loaded: Dictionary = CastLoader.load_cast()
	check(loaded.ok == true, "cast must load for mission test")
	var mission := {
		"id": "bad-mission",
		"title": "Bad",
		"levelId": "x",
		"allowedCast": ["neo", "not-a-real-shinobi"],
		"objectives": [{"id": "a", "kind": "infiltrate", "target": "y"}],
	}
	var v: Dictionary = MissionLoader.validate_mission(mission, loaded.cast)
	check(v.ok == false, "expected validate fail")
	check(v.can_start == false, "must not start")


func test_fixture_hub_scout_can_start() -> void:
	var loaded: Dictionary = CastLoader.load_cast()
	check(loaded.ok == true, "cast must load")
	var path: String = CastLoader.project_root().path_join("data/missions/_fixture-hub-scout.json")
	var raw: String = FileAccess.get_file_as_string(path)
	var mission: Dictionary = JSON.parse_string(raw) as Dictionary
	var v: Dictionary = MissionLoader.validate_mission(mission, loaded.cast)
	check(v.ok == true, "fixture should start: %s" % [v.errors])
	check(v.can_start == true, "can_start")


func test_traversal_level_id_rejected() -> void:
	## TC-07 companion: path traversal in levelId must not start.
	var loaded: Dictionary = CastLoader.load_cast()
	var mission := {
		"id": "evil",
		"title": "Evil",
		"levelId": "../etc/passwd",
		"allowedCast": ["neo"],
		"objectives": [{"id": "a", "kind": "infiltrate", "target": "y"}],
	}
	var v: Dictionary = MissionLoader.validate_mission(mission, loaded.cast)
	check(v.ok == false, "traversal levelId must fail")
	check(v.can_start == false, "must not start")
