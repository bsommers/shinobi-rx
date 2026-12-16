extends "res://tests/test_base.gd"
## TC-06 companion: AssetGate reports ok when lock+neo are present (Node integration covers the fail path).

const AssetGateScript: GDScript = preload("res://scripts/bootstrap/asset_gate.gd")


func test_asset_gate_passes_when_installed() -> void:
	var r: Dictionary = AssetGateScript.check("shinobi.neo.reference")
	check(r.get("ok") == true, "expected AssetGate ok after library.install; got %s" % str(r))
