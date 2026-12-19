extends CanvasLayer
## Mission HUD: objective, inventory, transient message, interact prompt, alert meter, end banner.

var objective: Label
var inventory: Label
var message: Label
var prompt: Label
var alert_bar: ProgressBar
var banner: PanelContainer
var banner_title: Label
var banner_sub: Label
var _msg_left: float = 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	objective = _label(root, Vector2(24, 20), 24)
	inventory = _label(root, Vector2(24, 56), 18)
	message = _label(root, Vector2(24, 86), 18)
	message.modulate = Color(1, 0.9, 0.5)
	var help := _label(root, Vector2(24, 0), 15)
	help.text = "WASD move · Mouse look (click to capture) · Space jump · Shift sprint · E interact · R restart · Esc free mouse"
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_top = -36
	help.modulate = Color(1, 1, 1, 0.7)
	prompt = _label(root, Vector2.ZERO, 22)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.offset_left = -300
	prompt.offset_right = 300
	prompt.offset_top = -110
	alert_bar = ProgressBar.new()
	alert_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	alert_bar.offset_left = -150
	alert_bar.offset_right = 150
	alert_bar.offset_top = 20
	alert_bar.offset_bottom = 40
	alert_bar.max_value = 1.0
	alert_bar.step = 0.0
	alert_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.3, 0.2)
	alert_bar.add_theme_stylebox_override("fill", fill)
	root.add_child(alert_bar)
	banner = PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.offset_left = -260
	banner.offset_right = 260
	banner.offset_top = -80
	banner.offset_bottom = 80
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.add_child(box)
	banner_title = Label.new()
	banner_title.add_theme_font_size_override("font_size", 40)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(banner_title)
	banner_sub = Label.new()
	banner_sub.add_theme_font_size_override("font_size", 18)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(banner_sub)
	banner.visible = false
	root.add_child(banner)


func _label(parent: Control, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l


func flash(text: String) -> void:
	message.text = text
	_msg_left = 3.0


func show_banner(title: String, sub: String) -> void:
	banner_title.text = title
	banner_sub.text = sub
	banner.visible = true
	prompt.text = ""


func refresh(state: RefCounted, alert: float) -> void:
	objective.text = state.objective()
	var parts: PackedStringArray = []
	var keys: Array = state.inventory.keys()
	keys.sort()
	for k: String in keys:
		parts.append("%s ×%d" % [k, int(state.inventory[k])])
	inventory.text = "Pack: " + (", ".join(parts) if not parts.is_empty() else "empty")
	alert_bar.value = alert
	alert_bar.visible = alert > 0.0


func _process(delta: float) -> void:
	if _msg_left > 0.0:
		_msg_left -= delta
		if _msg_left <= 0.0:
			message.text = ""
