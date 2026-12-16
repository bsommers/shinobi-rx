extends Node3D
## Main scene boot: refuse to run without a verified library install (plan.md TC-06).

const AssetGateScript: GDScript = preload("res://scripts/bootstrap/asset_gate.gd")


func _ready() -> void:
	AssetGateScript.assert_or_quit(get_tree())
