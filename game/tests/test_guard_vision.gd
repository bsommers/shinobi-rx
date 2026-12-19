extends "res://tests/test_base.gd"
## GV-01..02 and AG-01: guard sight cone, alert meter, export-aware AssetGate root.

const GV: GDScript = preload("res://scripts/mission/guard_vision.gd")
const AssetGateScript: GDScript = preload("res://scripts/bootstrap/asset_gate.gd")


func test_in_cone() -> void:
	var eye := Vector3(0, 1.6, 0)
	var fwd := Vector3(0, 0, -1)
	check(GV.in_cone(eye, fwd, Vector3(0, 1, -5), 9.0, 80.0), "straight ahead in range")
	check(not GV.in_cone(eye, fwd, Vector3(0, 1, 5), 9.0, 80.0), "behind")
	check(not GV.in_cone(eye, fwd, Vector3(0, 1, -10), 9.0, 80.0), "beyond range")
	# 35 deg off-axis is inside a 80 deg cone (half 40); 45 deg is outside.
	check(GV.in_cone(eye, fwd, Vector3(sin(deg_to_rad(35.0)) * 5, 1, -cos(deg_to_rad(35.0)) * 5), 9.0, 80.0), "inside fov edge")
	check(not GV.in_cone(eye, fwd, Vector3(sin(deg_to_rad(45.0)) * 5, 1, -cos(deg_to_rad(45.0)) * 5), 9.0, 80.0), "outside fov edge")
	check(not GV.in_cone(eye, Vector3.ZERO, Vector3(0, 1, -5), 9.0, 80.0), "zero forward sees nothing")
	check(GV.in_cone(eye, fwd, Vector3(0, 1.6, 0), 9.0, 80.0) == false, "same point is not a sighting")


func test_step_alert() -> void:
	var a: float = 0.0
	for i in 48:
		a = GV.step_alert(a, true, 1.0 / 60.0, 0.8, 0.5)
	check(is_equal_approx(a, 1.0), "fills in fill_s: %s" % a)
	a = GV.step_alert(a, true, 1.0, 0.8, 0.5)
	check(a == 1.0, "clamped at 1")
	a = GV.step_alert(1.0, false, 1.0, 0.8, 0.5)
	check(is_equal_approx(a, 0.5), "decays: %s" % a)
	a = GV.step_alert(0.1, false, 1.0, 0.8, 0.5)
	check(a == 0.0, "clamped at 0")
	check(GV.step_alert(0.3, true, 0.0, 0.8, 0.5) == 0.3, "dt 0 no change")


func test_asset_gate_root_for() -> void:
	check(AssetGateScript.root_for(false, "/r/shinobi-rx/game/", "/x/godot") == "/r/shinobi-rx", "editor: repo root")
	check(AssetGateScript.root_for(true, "/ignored/", "/opt/play/shinobi-rx.x86_64") == "/opt/play", "export: exe dir")
