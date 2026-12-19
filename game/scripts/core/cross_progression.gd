extends RefCounted
## Cross-progression unlock records — mirrors src/core/cross-progression.js and
## contracts/cross-progression.schema.json for the Godot runtime.

const KINDS := ["potion", "weapon-skin", "inventory-slot", "cosmetic"]
const ALLOWED_KEYS := ["sourceGame", "key", "kind", "payload", "earnedAt"]
const SOURCE_GAME := "pallet-runner"


## ^[a-z][a-z0-9._-]{0,63}$ without RegEx (keeps cold-import reliable).
static func is_unlock_key(key: String) -> bool:
	if key.is_empty() or key.length() > 64:
		return false
	var c0: String = key[0]
	if c0 < "a" or c0 > "z":
		return false
	for i in range(1, key.length()):
		var c: String = key[i]
		var ok: bool = (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "." or c == "_" or c == "-"
		if not ok:
			return false
	return true


static func validate_unlock(record: Variant) -> Dictionary:
	var errors: PackedStringArray = []
	if typeof(record) != TYPE_DICTIONARY:
		return {"ok": false, "errors": PackedStringArray(["unlock must be a JSON object"])}
	var r: Dictionary = record
	for k in r.keys():
		if not ALLOWED_KEYS.has(str(k)):
			errors.append('unknown unlock field "%s"' % k)
	if typeof(r.get("sourceGame")) != TYPE_STRING or r.get("sourceGame") != SOURCE_GAME:
		errors.append('unlock.sourceGame must be "%s"' % SOURCE_GAME)
	if typeof(r.get("key")) != TYPE_STRING or not is_unlock_key(r.get("key")):
		errors.append("unlock.key must match ^[a-z][a-z0-9._-]{0,63}$")
	if typeof(r.get("kind")) != TYPE_STRING or not KINDS.has(r.get("kind")):
		errors.append("unlock.kind must be one of %s" % "|".join(KINDS))
	if r.has("payload") and typeof(r.payload) != TYPE_DICTIONARY:
		errors.append("unlock.payload must be an object")
	if r.has("earnedAt") and (typeof(r.earnedAt) != TYPE_STRING or str(r.earnedAt).length() > 40):
		errors.append("unlock.earnedAt must be a string of at most 40 characters")
	return {"ok": errors.is_empty(), "errors": errors}
