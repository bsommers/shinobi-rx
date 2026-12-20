extends "res://tests/test_base.gd"
## MS-01..06: player-facing Sagano mission rules (pure, no nodes).

const MissionState: GDScript = preload("res://scripts/mission/mission_state.gd")


func _recipe() -> Dictionary:
	var f := FileAccess.open("res://data/recipes/scout-tonic.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _ms() -> RefCounted:
	return MissionState.new(_recipe(), 3)


func test_fresh_state() -> void:
	var s: RefCounted = _ms()
	check(s.phase == "playing", "starts playing")
	check(int(s.inventory.get("spirit-water", 0)) == 1, "starts with spirit-water")
	check("bamboo fiber" in s.objective().to_lower(), "first objective is fiber: %s" % s.objective())


func test_craft_without_fiber_fails() -> void:
	var s: RefCounted = _ms()
	var r: Dictionary = s.craft()
	check(not r.ok, "craft fails without fiber")
	check(s.inventory == {"spirit-water": 1}, "inventory unchanged: %s" % s.inventory)
	check("bamboo-fiber" in s.last_message, "message names missing item: %s" % s.last_message)


func test_craft_after_fiber() -> void:
	var s: RefCounted = _ms()
	check(s.pickup("bamboo-fiber"), "pickup ok")
	check("alembic" in s.objective().to_lower(), "objective is craft: %s" % s.objective())
	var r: Dictionary = s.craft()
	check(r.ok, "craft ok")
	check(s.inventory == {"scout-tonic": 1}, "inputs consumed: %s" % s.inventory)
	check("night-lotus" in s.objective().to_lower(), "objective is lotus: %s" % s.objective())


func test_deliver_needs_tonic_and_lotus() -> void:
	var s: RefCounted = _ms()
	s.pickup("night-lotus")
	s.pickup("night-lotus")
	s.pickup("night-lotus")
	var r: Dictionary = s.deliver()
	check(not r.ok and s.phase == "playing", "no tonic: not delivered")
	check(str(r.reason) != "", "reason set")
	s = _ms()
	s.pickup("bamboo-fiber")
	s.craft()
	s.pickup("night-lotus")
	s.pickup("night-lotus")
	r = s.deliver()
	check(not r.ok and s.phase == "playing", "2/3 lotus: not delivered")
	check("2/3" in str(r.reason), "reason shows count: %s" % r.reason)


func test_full_loop_wins_and_freezes() -> void:
	var s: RefCounted = _ms()
	s.pickup("bamboo-fiber")
	s.craft()
	for i in 3:
		s.pickup("night-lotus")
	check("extraction" in s.objective().to_lower(), "objective is deliver: %s" % s.objective())
	var r: Dictionary = s.deliver()
	check(r.ok and s.phase == "won", "won")
	check(not s.pickup("night-lotus"), "pickup after win is a no-op")
	check(not s.craft().ok, "craft after win is a no-op")
	s.catch_player()
	check(s.phase == "won", "win is never overwritten")


func test_catch_and_fall() -> void:
	var s: RefCounted = _ms()
	s.catch_player()
	check(s.phase == "caught", "caught")
	s.fall()
	check(s.phase == "caught", "fall does not overwrite caught")
	s = _ms()
	s.fall()
	check(s.phase == "fell", "fell")
	check(not s.deliver().ok, "no deliver after fail")


func test_apply_unlock_state_and_summary() -> void:
	var s: RefCounted = _ms()
	check(s.unlock_summary() == "", "empty unlock summary by default")
	s.apply_unlock_state({
		"unlocks": {
			"z.skin": {"sourceGame": "pallet-runner", "key": "z.skin", "kind": "cosmetic"},
			"a.skin": {"sourceGame": "pallet-runner", "key": "a.skin", "kind": "cosmetic"},
			"m.skin": {"sourceGame": "pallet-runner", "key": "m.skin", "kind": "cosmetic"},
		},
		"inventory": {"scout-tonic": 2},
		"slots": 1,
	})
	check(s.count("spirit-water") == 1, "spirit-water preserved")
	check(s.count("scout-tonic") == 2, "potion grant added")
	check(s.bonus_slots == 1, "bonus slot added")
	var summary: String = s.unlock_summary()
	check("Pallet Unlocks (3): a.skin, m.skin +1 more" in summary, "sorted summary: %s" % summary)
	check("+1 slot" in summary, "slot suffix in summary: %s" % summary)


func test_castle_recipe_and_reagent_from_data() -> void:
	var f := FileAccess.open("res://data/recipes/shade-draught.json", FileAccess.READ)
	var s: RefCounted = MissionState.new(JSON.parse_string(f.get_as_text()), 4, "moon-orchid")
	check(s.ingredient == "iron-moss" and s.product == "shade-draught", "ingredient/product from recipe")
	check(s.objective() == "Find iron moss", "first objective names the ingredient: %s" % s.objective())
	check(s.deliver().reason == "Craft a Shade Draught first", "deliver needs the draught: %s" % s.last_message)
	s.pickup("iron-moss")
	check(s.craft().ok and s.count("shade-draught") == 1, "crafts shade draught: %s" % s.inventory)
	check(s.objective() == "Gather moon-orchid 0/4", "gather objective: %s" % s.objective())
	check(s.deliver().reason == "Need Moon-Orchid 0/4", "needs orchids: %s" % s.last_message)
	for i in 4:
		s.pickup("moon-orchid")
	check(s.deliver().ok and s.phase == "won", "delivers 4 orchids")
