extends CanvasLayer
## Mission HUD: objective, inventory, unlock badge, transient message, interact prompt, alert meter, pause menu, end banner.

signal pause_toggle_requested
signal resume_requested
signal restart_requested
signal title_requested
signal quit_requested

var objective: Label
var inventory: Label
var unlocks_label: Label
var message: Label
var prompt: Label
var alert_bar: ProgressBar
var pause_panel: PanelContainer
var resume_button: Button
var pause_restart_button: Button
var pause_title_button: Button
var pause_quit_button: Button
var banner: PanelContainer
var banner_title: Label
var banner_sub: Label
var banner_restart_button: Button
var banner_title_button: Button
var _msg_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	objective = _label(root, Vector2(24, 20), 24)
	inventory = _label(root, Vector2(24, 56), 18)
	message = _label(root, Vector2(24, 86), 18)
	message.modulate = Color(1, 0.9, 0.5)
	unlocks_label = _label(root, Vector2.ZERO, 16)
	unlocks_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	unlocks_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	unlocks_label.offset_left = -520
	unlocks_label.offset_right = -24
	unlocks_label.offset_top = 20
	unlocks_label.modulate = Color(0.65, 0.92, 1.0)
	unlocks_label.visible = false
	var help := _label(root, Vector2(24, 0), 15)
	help.text = "WASD move · Mouse look (click to capture) · Space jump · Shift sprint · Wheel or -/= zoom · E interact · R restart · Esc pause"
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
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -180
	pause_panel.offset_right = 180
	pause_panel.offset_top = -140
	pause_panel.offset_bottom = 140
	var pbox := VBoxContainer.new()
	pbox.alignment = BoxContainer.ALIGNMENT_CENTER
	pbox.add_theme_constant_override("separation", 10)
	pause_panel.add_child(pbox)
	var ptitle := Label.new()
	ptitle.text = "PAUSED"
	ptitle.add_theme_font_size_override("font_size", 32)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pbox.add_child(ptitle)
	resume_button = _button("Resume  (Esc)", func() -> void: resume_requested.emit())
	pause_restart_button = _button("Restart  (R)", func() -> void: restart_requested.emit())
	pause_title_button = _button("Title Screen", func() -> void: title_requested.emit())
	pause_quit_button = _button("Quit", func() -> void: quit_requested.emit())
	pbox.add_child(resume_button)
	pbox.add_child(pause_restart_button)
	pbox.add_child(pause_title_button)
	pbox.add_child(pause_quit_button)
	pause_panel.visible = false
	root.add_child(pause_panel)
	banner = PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.offset_left = -260
	banner.offset_right = 260
	banner.offset_top = -110
	banner.offset_bottom = 110
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	banner.add_child(box)
	banner_title = Label.new()
	banner_title.add_theme_font_size_override("font_size", 40)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(banner_title)
	banner_sub = Label.new()
	banner_sub.add_theme_font_size_override("font_size", 18)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(banner_sub)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	banner_restart_button = _button("Restart  (R)", func() -> void: restart_requested.emit())
	banner_title_button = _button("Title Screen", func() -> void: title_requested.emit())
	actions.add_child(banner_restart_button)
	actions.add_child(banner_title_button)
	box.add_child(actions)
	banner.visible = false
	root.add_child(banner)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(180, 36)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	return b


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


func set_paused(is_paused: bool) -> void:
	pause_panel.visible = is_paused
	if is_paused:
		prompt.text = ""
		resume_button.grab_focus.call_deferred()


func show_banner(title: String, sub: String) -> void:
	pause_panel.visible = false
	banner_title.text = title
	banner_sub.text = sub
	banner.visible = true
	prompt.text = ""
	banner_restart_button.grab_focus.call_deferred()


func refresh(state: RefCounted, alert: float) -> void:
	objective.text = state.objective()
	var parts: PackedStringArray = []
	var keys: Array = state.inventory.keys()
	keys.sort()
	for k: String in keys:
		parts.append("%s ×%d" % [k, int(state.inventory[k])])
	inventory.text = "Pack: " + (", ".join(parts) if not parts.is_empty() else "empty")
	var summary: String = state.unlock_summary()
	unlocks_label.text = summary
	unlocks_label.visible = not summary.is_empty()
	alert_bar.value = alert
	alert_bar.visible = alert > 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_toggle_requested.emit()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _msg_left > 0.0:
		_msg_left -= delta
		if _msg_left <= 0.0:
			message.text = ""
