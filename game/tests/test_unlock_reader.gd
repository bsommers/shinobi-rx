extends "res://tests/test_base.gd"
## Task 5 companion: Godot UnlockReader matches src/core/unlock-reader.js (UC-01..UC-07).

const UnlockReader: GDScript = preload("res://scripts/core/unlock_reader.gd")
const CrossProgression: GDScript = preload("res://scripts/core/cross_progression.gd")


func _fixtures_dir() -> String:
	return ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir().path_join("test/fixtures/unlocks")


func _rec(key: String, kind: String, payload: Dictionary = {}) -> Dictionary:
	var r := {"sourceGame": "pallet-runner", "key": key, "kind": kind}
	if not payload.is_empty():
		r["payload"] = payload
	return r


func test_validate_rejects_bad_records() -> void:
	check(CrossProgression.validate_unlock(_rec("a", "cosmetic")).ok, "minimal ok")
	var wrong_src := _rec("a", "cosmetic")
	wrong_src.sourceGame = "other-game"
	check(not CrossProgression.validate_unlock(wrong_src).ok, "sourceGame")
	var extra := _rec("a", "cosmetic")
	extra["extra"] = 1
	check(not CrossProgression.validate_unlock(extra).ok, "unknown field")
	check(not CrossProgression.validate_unlock(_rec("a", "gold")).ok, "kind")
	check(not CrossProgression.validate_unlock(_rec("Upper", "cosmetic")).ok, "key")
	check(not CrossProgression.validate_unlock(null).ok, "null")


func test_cosmetic_records_without_inventory() -> void:
	var start: Dictionary = UnlockReader.empty_state()
	start.inventory["spirit-water"] = 1
	var r: Dictionary = UnlockReader.apply_unlock(start, _rec("high-bay.cleared.neo", "cosmetic"))
	check(r.ok, "apply ok")
	check(r.state.inventory == {"spirit-water": 1}, "inventory untouched")
	check(r.state.unlocks.has("high-bay.cleared.neo"), "unlock recorded")
	check(start.unlocks.is_empty(), "caller state not mutated")


func test_potion_and_slot_grant_once() -> void:
	var s: Dictionary = UnlockReader.empty_state()
	for i in 3:
		s = UnlockReader.apply_unlock(s, _rec("p", "potion", {"itemId": "scout-tonic", "count": 2})).state
		s = UnlockReader.apply_unlock(s, _rec("slot.a", "inventory-slot")).state
	check(int(s.inventory.get("scout-tonic", 0)) == 2, "potion granted once: %s" % s.inventory)
	check(int(s.slots) == 1, "slot granted once")


func test_bad_potion_payload_rejected() -> void:
	for payload in [{"itemId": "Bad Id", "count": 1}, {"itemId": "scout-tonic", "count": 0}, {"itemId": "scout-tonic", "count": 1.5}, {"itemId": "scout-tonic"}]:
		var r: Dictionary = UnlockReader.apply_unlock(UnlockReader.empty_state(), _rec("p", "potion", payload))
		check(not r.ok, "reject %s" % payload)
		check(r.state.unlocks.is_empty(), "no partial apply")


func test_unsafe_file_names_rejected() -> void:
	for bad in ["../etc/passwd.json", "/etc/passwd.json", "a/b.json", ".json", ".hidden.json", "Upper.json", "x.json.bak", "a\\b.json"]:
		check(UnlockReader.key_from_file_name(bad) == "", "reject %s" % bad)
	check(UnlockReader.key_from_file_name("high-bay-bulk-aisle.cleared.neo.json") == "high-bay-bulk-aisle.cleared.neo", "dotted key")


func test_consume_fixture_dir() -> void:
	var r: Dictionary = UnlockReader.consume_dir(_fixtures_dir())
	check(Array(r.applied) == ["high-bay-bulk-aisle.cleared.neo"], "applied: %s" % [r.applied])
	check(r.skipped.size() == 1 and r.skipped[0].file == "bad-source.json", "skipped: %s" % [r.skipped])
	check(r.state.inventory.is_empty(), "cosmetic not in inventory")


func test_missing_dir_is_empty() -> void:
	var r: Dictionary = UnlockReader.consume_dir(_fixtures_dir().path_join("no-such-dir"))
	check(r.applied.is_empty() and r.skipped.is_empty(), "empty")


func test_pick_unlock_dir_precedence() -> void:
	var fake_root: String = _fixtures_dir().path_join("no-such-root")
	check(UnlockReader.pick_unlock_dir(fake_root, PackedStringArray(["--unlocks-dir=/cli/eq"]), "/env/dir") == "/cli/eq", "--unlocks-dir= wins")
	check(UnlockReader.pick_unlock_dir(fake_root, PackedStringArray(["--unlocks-dir", "/cli/arg"]), "/env/dir") == "/cli/arg", "--unlocks-dir arg wins")
	check(UnlockReader.pick_unlock_dir(fake_root, PackedStringArray([]), "/env/dir") == "/env/dir", "env wins when no CLI flag")
	check(UnlockReader.pick_unlock_dir(fake_root, PackedStringArray([]), "") == "", "empty when nothing present")
