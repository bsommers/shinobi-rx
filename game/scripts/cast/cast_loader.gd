extends RefCounted
## Loads repo-root data/cast.json and checks libraryAssetId / lookIds under assets/library.
## Mirrors src/core/cast.js for the Godot runtime (HUD / character select).

const ROLES := {
	"guild-master": true,
	"infiltrator": true,
	"demolitions-flora": true,
	"vanguard": true,
	"antagonist": true,
	"npc": true,
}


static func project_root() -> String:
	return ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir()


static func load_cast(path: String = "") -> Dictionary:
	var cast_path := path if path != "" else project_root().path_join("data/cast.json")
	if not FileAccess.file_exists(cast_path):
		return {"ok": false, "errors": ["cast file missing: %s" % cast_path], "cast": {}}
	var raw := FileAccess.get_file_as_string(cast_path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "errors": ["cast JSON must be an object"], "cast": {}}
	var cast: Dictionary = parsed
	var v := validate_cast(cast)
	if not v.ok:
		return {"ok": false, "errors": v.errors, "cast": cast}
	var lib := project_root().path_join("assets/library")
	var r := resolve_library_ids(cast, lib)
	if not r.ok:
		return {"ok": false, "errors": ["missing library assets: %s" % ", ".join(r.missing)], "cast": cast}
	return {"ok": true, "errors": [], "cast": cast}


static func validate_cast(cast: Dictionary) -> Dictionary:
	var errors: PackedStringArray = []
	if not cast.has("version") or int(cast.version) < 1:
		errors.append("version must be an integer >= 1")
	if not cast.has("members") or typeof(cast.members) != TYPE_ARRAY or cast.members.is_empty():
		errors.append("members must be a non-empty array")
		return {"ok": false, "errors": errors}
	var seen := {}
	for i in cast.members.size():
		var m: Variant = cast.members[i]
		if typeof(m) != TYPE_DICTIONARY:
			errors.append("members[%d] must be an object" % i)
			continue
		var member: Dictionary = m
		var id := str(member.get("id", ""))
		if id == "" or seen.has(id):
			errors.append("members[%d].id invalid or duplicated" % i)
		seen[id] = true
		var lib_id := str(member.get("libraryAssetId", ""))
		if not lib_id.begins_with("shinobi."):
			errors.append("members[%d].libraryAssetId must start with shinobi." % i)
		var role := str(member.get("role", ""))
		if not ROLES.has(role):
			errors.append("members[%d].role invalid" % i)
	return {"ok": errors.is_empty(), "errors": errors}


static func resolve_library_ids(cast: Dictionary, library_root: String) -> Dictionary:
	var missing: PackedStringArray = []
	for m in cast.members:
		var lib_id := str(m.get("libraryAssetId", ""))
		var asset := library_root.path_join(lib_id).path_join("asset.json")
		if not FileAccess.file_exists(asset):
			missing.append(lib_id)
		if m.has("lookIds"):
			for lid in m.lookIds:
				var look_path := library_root.path_join(str(lid)).path_join("asset.json")
				if not FileAccess.file_exists(look_path):
					missing.append(str(lid))
	return {"ok": missing.is_empty(), "missing": missing}


static func get_member(cast: Dictionary, id: String) -> Dictionary:
	for m in cast.get("members", []):
		if str(m.get("id", "")) == id:
			return m
	return {}
