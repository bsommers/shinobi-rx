extends RefCounted
## Consume Pallet Runner unlock drops (<dir>/<key>.json) — mirrors src/core/unlock-reader.js.
## State: {inventory: {itemId: count}, unlocks: {key: record}, slots: int}. Grants happen once per key.

const CrossProgression: GDScript = preload("res://scripts/core/cross_progression.gd")
const AssetGateScript: GDScript = preload("res://scripts/bootstrap/asset_gate.gd")

const MAX_UNLOCK_FILES := 256
const MAX_UNLOCK_BYTES := 16384
const MAX_GRANT := 99


static func pick_unlock_dir(project_root: String, cmdline_args: PackedStringArray, env_dir: String) -> String:
	var n: int = cmdline_args.size()
	for i in range(n):
		var a: String = cmdline_args[i]
		if a.begins_with("--unlocks-dir="):
			var v: String = a.substr(14).strip_edges()
			if not v.is_empty():
				return v
		elif a == "--unlocks-dir" and i + 1 < n:
			var v2: String = cmdline_args[i + 1].strip_edges()
			if not v2.is_empty():
				return v2
	var env_clean: String = env_dir.strip_edges()
	if not env_clean.is_empty():
		return env_clean
	var local_dir: String = project_root.path_join("unlocks")
	if DirAccess.dir_exists_absolute(local_dir):
		return local_dir
	var sibling_dir: String = project_root.get_base_dir().path_join("pallet-runner/out/unlocks")
	if DirAccess.dir_exists_absolute(sibling_dir):
		return sibling_dir
	return ""


static func default_unlock_dir() -> String:
	return pick_unlock_dir(AssetGateScript.project_root(), OS.get_cmdline_user_args(), OS.get_environment("SHINOBI_UNLOCKS_DIR"))


static func empty_state() -> Dictionary:
	return {"inventory": {}, "unlocks": {}, "slots": 0}


## "<key>.json" -> key, or "" when the name is not a safe unlock drop file name.
static func key_from_file_name(file_name: String) -> String:
	if not file_name.ends_with(".json"):
		return ""
	var key: String = file_name.substr(0, file_name.length() - 5)
	return key if CrossProgression.is_unlock_key(key) else ""


static func _is_item_id(item_id: String) -> bool:
	if item_id.is_empty() or item_id.length() > 64:
		return false
	var c0: String = item_id[0]
	if c0 < "a" or c0 > "z":
		return false
	for i in range(1, item_id.length()):
		var c: String = item_id[i]
		if not ((c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "-"):
			return false
	return true


static func _potion_grant(payload: Variant) -> Dictionary:
	if typeof(payload) != TYPE_DICTIONARY:
		return {"grant": {}, "errors": PackedStringArray()}
	var p: Dictionary = payload
	if not p.has("itemId") and not p.has("count"):
		return {"grant": {}, "errors": PackedStringArray()}
	var errors: PackedStringArray = []
	if typeof(p.get("itemId")) != TYPE_STRING or not _is_item_id(p.get("itemId")):
		errors.append("potion payload.itemId must match ^[a-z][a-z0-9-]{0,63}$")
	var c: Variant = p.get("count")
	var numeric: bool = typeof(c) == TYPE_INT or typeof(c) == TYPE_FLOAT
	if not numeric or float(c) != floorf(float(c)) or float(c) < 1.0 or float(c) > MAX_GRANT:
		errors.append("potion payload.count must be an integer 1..%d" % MAX_GRANT)
	if not errors.is_empty():
		return {"grant": {}, "errors": errors}
	return {"grant": {"itemId": str(p.itemId), "count": int(c)}, "errors": errors}


static func apply_unlock(state: Dictionary, record: Variant) -> Dictionary:
	var v: Dictionary = CrossProgression.validate_unlock(record)
	if not v.ok:
		return {"ok": false, "errors": v.errors, "state": state}
	var r: Dictionary = record
	var pg: Dictionary = {"grant": {}, "errors": PackedStringArray()}
	if r.kind == "potion":
		pg = _potion_grant(r.get("payload"))
	if not pg.errors.is_empty():
		return {"ok": false, "errors": pg.errors, "state": state}
	var key: String = r.key
	var seen: bool = state.unlocks.has(key)
	var unlocks: Dictionary = state.unlocks.duplicate()
	unlocks[key] = r
	var next := {"inventory": state.inventory.duplicate(), "unlocks": unlocks, "slots": int(state.slots)}
	if not seen:
		var grant: Dictionary = pg.grant
		if not grant.is_empty():
			next.inventory[grant.itemId] = int(next.inventory.get(grant.itemId, 0)) + int(grant.count)
		if r.kind == "inventory-slot":
			next.slots += 1
	return {"ok": true, "errors": PackedStringArray(), "state": next}


static func apply_unlocks(state: Dictionary, records: Array) -> Dictionary:
	var s: Dictionary = state
	var applied: PackedStringArray = []
	var skipped: Array = []
	for rec in records:
		var r: Dictionary = apply_unlock(s, rec)
		if r.ok:
			s = r.state
			applied.append(str(rec.key))
		else:
			skipped.append({"key": str(rec.get("key", "")) if typeof(rec) == TYPE_DICTIONARY else "", "errors": r.errors})
	return {"state": s, "applied": applied, "skipped": skipped}


## Read every <key>.json under dir. Never fails the whole load; a missing dir is empty.
static func load_unlocks(dir: String) -> Dictionary:
	var records: Array = []
	var skipped: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return {"records": records, "skipped": skipped}
	var names: Array = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	names.sort()
	var taken: int = 0
	for file_name: String in names:
		var key: String = key_from_file_name(file_name)
		if key.is_empty():
			skipped.append({"file": file_name, "errors": PackedStringArray(["unsafe unlock file name (rejected by safe path rules)"])})
			continue
		if taken >= MAX_UNLOCK_FILES:
			skipped.append({"file": file_name, "errors": PackedStringArray(["unlock file limit of %d reached" % MAX_UNLOCK_FILES])})
			continue
		taken += 1
		var f := FileAccess.open(dir.path_join(file_name), FileAccess.READ)
		if f == null:
			skipped.append({"file": file_name, "errors": PackedStringArray(["cannot read unlock"])})
			continue
		if f.get_length() > MAX_UNLOCK_BYTES:
			skipped.append({"file": file_name, "errors": PackedStringArray(["unlock file exceeds %d bytes" % MAX_UNLOCK_BYTES])})
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		var v: Dictionary = CrossProgression.validate_unlock(parsed)
		if parsed == null:
			skipped.append({"file": file_name, "errors": PackedStringArray(["cannot parse unlock JSON"])})
		elif not v.ok:
			skipped.append({"file": file_name, "errors": v.errors})
		elif parsed.key != key:
			skipped.append({"file": file_name, "errors": PackedStringArray(['unlock.key does not match file name "%s"' % file_name])})
		else:
			records.append(parsed)
	return {"records": records, "skipped": skipped}


static func consume_dir(dir: String, state: Dictionary = {}) -> Dictionary:
	var start: Dictionary = state if not state.is_empty() else empty_state()
	var loaded: Dictionary = load_unlocks(dir)
	var r: Dictionary = apply_unlocks(start, loaded.records)
	var skipped: Array = loaded.skipped.duplicate()
	for s in r.skipped:
		skipped.append({"file": "%s.json" % s.key, "errors": s.errors})
	return {"applied": r.applied, "skipped": skipped, "state": r.state}
