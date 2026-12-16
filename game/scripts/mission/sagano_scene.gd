extends Node3D
## Loads Sagano bamboo level from res://data/levels/sagano-bamboo.json (Task 3 slice).


func _ready() -> void:
	var level: Node = $Level
	var err: Error = level.load_file("res://data/levels/sagano-bamboo.json")
	if err != OK:
		push_error("Sagano: failed to load level (%s)" % error_string(err))
