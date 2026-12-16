extends "res://tests/test_base.gd"
## TC-01 companion: Godot cast loader resolves 4 heroes + Orochi against assets/library.

const CastLoader: GDScript = preload("res://scripts/cast/cast_loader.gd")


func test_load_cast_resolves_heroes_and_orochi() -> void:
	var r: Dictionary = CastLoader.load_cast()
	check(r.ok == true, "cast load failed: %s" % [r.get("errors", [])])
	var cast: Dictionary = r.cast
	check(CastLoader.get_member(cast, "orochi").size() > 0, "orochi missing")
	for id in ["ned", "neo", "kiko", "benkai"]:
		check(CastLoader.get_member(cast, id).size() > 0, "hero missing: %s" % id)
