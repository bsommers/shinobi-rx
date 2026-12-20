extends Control
## Title screen (run/main_scene): AssetGate (TC-06) first, then one Play button per mission (MissionScene.MISSIONS).

const AssetGateScript: GDScript = preload("res://scripts/bootstrap/asset_gate.gd")
const UnlockReader: GDScript = preload("res://scripts/core/unlock_reader.gd")
const MissionScene: GDScript = preload("res://scripts/mission/mission_scene.gd")
const MissionState: GDScript = preload("res://scripts/mission/mission_state.gd")
const MISSION_SCENE := "res://scenes/mission.tscn"

var play_button: Button
var mission_buttons: Dictionary = {}
var unlocks_label: Label
var unlock_dir_override: Variant = null


func _ready() -> void:
	if not AssetGateScript.assert_or_quit(get_tree()):
		return
	get_tree().paused = false
	MissionScene.ensure_actions()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -320
	box.offset_right = 320
	box.offset_top = -280
	box.offset_bottom = 280
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var logo := TextureRect.new()
	if ResourceLoader.exists("res://icon.svg"):
		logo.texture = load("res://icon.svg")
	logo.custom_minimum_size = Vector2(0, 110)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(logo)
	box.add_child(_label("SHINOBI RX", 52, Color(0.55, 0.9, 1.0)))
	box.add_child(_label("Choose a mission", 22, Color.WHITE))
	for id: String in MissionScene.MISSIONS:
		var m: Dictionary = MissionScene.read_data("missions", id)
		if m.is_empty():
			continue
		var b := Button.new()
		b.text = "Play: %s" % str(m.get("title", id))
		b.custom_minimum_size = Vector2(360, 46)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(start.bind(id))
		box.add_child(b)
		box.add_child(_label(_summary(m), 14, Color(0.8, 0.8, 0.85)))
		mission_buttons[id] = b
		if play_button == null:
			play_button = b
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(240, 40)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit)
	var udir: String = str(unlock_dir_override) if unlock_dir_override != null else UnlockReader.default_unlock_dir()
	var applied: PackedStringArray = PackedStringArray()
	if not udir.is_empty():
		var rep: Dictionary = UnlockReader.consume_dir(udir)
		applied = rep.applied
	unlocks_label = _label("", 14, Color(0.65, 0.92, 1.0))
	if not applied.is_empty():
		var keys: Array = Array(applied)
		keys.sort()
		var shown: PackedStringArray = []
		for i in range(mini(keys.size(), 2)):
			shown.append(str(keys[i]))
		var key_text: String = ", ".join(shown)
		if keys.size() > 2:
			key_text += " +%d more" % (keys.size() - 2)
		unlocks_label.text = "Pallet Runner unlocks active (%d): %s" % [keys.size(), key_text]
		unlocks_label.visible = true
	else:
		unlocks_label.visible = false
	box.add_child(unlocks_label)
	box.add_child(_label("WASD move · Mouse look · Space jump · Shift sprint · E interact · R restart · Esc pause", 14, Color(0.7, 0.7, 0.75)))
	if play_button != null:
		play_button.grab_focus.call_deferred()
	if "--autostart" in OS.get_cmdline_user_args():
		var id: String = MissionScene.cmdline_mission()
		start.call_deferred(id if not id.is_empty() else MissionScene.DEFAULT_MISSION)


## "Craft a Scout Tonic, steal 3 Night-Lotus past the guards, reach extraction."
func _summary(m: Dictionary) -> String:
	var g: Dictionary = MissionScene.gather_objective(m)
	var recipe: Dictionary = MissionScene.read_data("recipes", str(m.get("recipeId", "")))
	var craft: String = str(recipe.get("name", "tonic"))
	return "Craft a %s, steal %d %s past the guards, reach extraction." % [craft, g.count, MissionState.title_case(g.target)]


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func start(mission_id: String = MissionScene.DEFAULT_MISSION) -> void:
	MissionScene.select(mission_id)
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(MISSION_SCENE)
