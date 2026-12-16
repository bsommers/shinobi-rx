extends RefCounted
## Mission validate + cast binding (TC-04). Unknown allowedCast ids → can_start false.

const OBJ_KINDS := {
	"gather": true,
	"infiltrate": true,
	"rescue": true,
	"deliver": true,
	"synthesize": true,
	"eliminate": true,
}


static func validate_mission(mission: Dictionary, cast: Dictionary) -> Dictionary:
	var errors: PackedStringArray = []
	if str(mission.get("id", "")) == "":
		errors.append("id required")
	if str(mission.get("title", "")) == "":
		errors.append("title required")
	if str(mission.get("levelId", "")) == "":
		errors.append("levelId required")
	var objectives: Variant = mission.get("objectives", [])
	if typeof(objectives) != TYPE_ARRAY or objectives.is_empty():
		errors.append("objectives must be a non-empty array")
	else:
		for o in objectives:
			if not OBJ_KINDS.has(str(o.get("kind", ""))):
				errors.append("objective kind invalid")
	var known := {}
	for m in cast.get("members", []):
		known[str(m.get("id", ""))] = true
	if mission.has("allowedCast"):
		for id in mission.allowedCast:
			var sid := str(id)
			if not known.has(sid):
				errors.append('allowedCast unknown character id "%s" — do not start' % sid)
	var ok := errors.is_empty()
	return {"ok": ok, "errors": errors, "can_start": ok}
