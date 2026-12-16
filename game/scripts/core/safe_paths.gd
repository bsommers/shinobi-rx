extends RefCounted
class_name SafePaths
## Safe path rules for mission level asset resolution (TC-07 companion).
## Rejects traversal / absolute / dotted segments before any path_join under a root.


static func is_safe_rel(p: String) -> bool:
	if p.is_empty() or p.length() > 240:
		return false
	if p.contains(String.chr(0)) or p.contains("\\") or p.begins_with("/"):
		return false
	# Reject Windows drive letters (e.g. C:...).
	if p.length() >= 2 and p[1] == ":" and ((p[0] >= "a" and p[0] <= "z") or (p[0] >= "A" and p[0] <= "Z")):
		return false
	var parts: PackedStringArray = p.split("/")
	for s in parts:
		if s.is_empty() or s == "." or s == "..":
			return false
	return true


static func _is_level_id(level_id: String) -> bool:
	# ^[a-z][a-z0-9-]{0,63}$ without RegEx (keeps cold-import reliable).
	if level_id.is_empty() or level_id.length() > 64:
		return false
	var c0: String = level_id[0]
	if c0 < "a" or c0 > "z":
		return false
	for i in range(1, level_id.length()):
		var c: String = level_id[i]
		var ok: bool = (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "-"
		if not ok:
			return false
	return true


## levelId → "<id>.json" under a levels root, or "" when rejected.
static func mission_level_rel(level_id: String) -> String:
	if not is_safe_rel(level_id) or level_id.contains("/"):
		return ""
	if not _is_level_id(level_id):
		return ""
	return "%s.json" % level_id


## Resolve levels_root / <levelId>.json. Returns {ok, path, error}.
static func resolve_mission_level_path(levels_root: String, level_id: String) -> Dictionary:
	var rel := mission_level_rel(level_id)
	if rel.is_empty():
		return {
			"ok": false,
			"path": "",
			"error": 'unsafe or invalid levelId (rejected by safe path rules): "%s"' % level_id,
		}
	var abs_path := levels_root.path_join(rel)
	var root_norm := levels_root.replace("\\", "/")
	while root_norm.ends_with("/"):
		root_norm = root_norm.substr(0, root_norm.length() - 1)
	var abs_norm := abs_path.replace("\\", "/")
	if abs_norm != root_norm and not abs_norm.begins_with(root_norm + "/"):
		return {"ok": false, "path": "", "error": "path escapes root: %s" % level_id}
	if abs_norm.contains("/../") or abs_norm.ends_with("/.."):
		return {"ok": false, "path": "", "error": "path escapes root: %s" % level_id}
	return {"ok": true, "path": abs_path, "error": ""}
