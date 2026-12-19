extends RefCounted
## Guard sight rules (pure): flat XZ view cone plus an alert meter that fills while seen and decays otherwise.


static func in_cone(eye: Vector3, forward: Vector3, target: Vector3, range_m: float, fov_deg: float) -> bool:
	var to := target - eye
	var dist := to.length()
	if dist < 0.001 or dist > range_m:
		return false
	var f := Vector2(forward.x, forward.z)
	var t := Vector2(to.x, to.z)
	if f.length() < 0.001 or t.length() < 0.001:
		return false
	return absf(f.angle_to(t)) <= deg_to_rad(fov_deg) * 0.5


static func step_alert(alert: float, seen: bool, dt: float, fill_s: float, decay_per_s: float) -> float:
	if seen:
		return clampf(alert + dt / maxf(fill_s, 0.001), 0.0, 1.0)
	return clampf(alert - dt * decay_per_s, 0.0, 1.0)
