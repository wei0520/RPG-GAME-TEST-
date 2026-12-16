extends ColorRect

signal closed(to_title: bool)
signal fullscreen_requested

const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")
const Copy = preload("res://文字/選單與序章文字.gd").Pause
const Words = preload("res://文字/共用文字.gd")
const PAPER := Color("#e2d6c2")
var _confirming := false
var _heading: Label
var _warning: Label
var _resume: Button
var _title: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	color = Color("#060606b8")
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	add_child(panel)
	panel.size = Vector2(324, 252)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var frame := Ui.box(Color("#151411fa"), Color("#766c5a"))
	frame.set_corner_radius_all(2)
	panel.add_theme_stylebox_override("panel", frame)
	_heading = Ui.label(panel, Copy.TITLE, Vector2(0, 25), 324, 30, PAPER)
	_heading.theme_type_variation = &"JourneyHeading"
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning = Ui.label(panel, Copy.WARNING, Vector2(0, 75), 324, 15, Ui.MUTED)
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.hide()
	var rule := ColorRect.new()
	rule.color = Color("#766c5a")
	rule.position = Vector2(78, 87)
	rule.size = Vector2(168, 1)
	panel.add_child(rule)
	_warning.visibility_changed.connect(func(): rule.visible = not _warning.visible)
	_resume = _choice(panel, Copy.RESUME, 112, _back)
	_title = _choice(panel, Words.TITLE, 168, _request_title)
	_resume.grab_focus()


func _choice(panel: Panel, caption: String, y: int, action: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"JourneyCommand"
	button.text = caption
	button.position = Vector2(42, y)
	button.size = Vector2(240, 46)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_stylebox_override("normal", Ui.box(Color.TRANSPARENT))
	var selected := Ui.box(Color("#2a2721"), Color("#87795f"))
	for state in ["focus", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, selected)
	button.add_theme_color_override("font_color", Ui.MUTED)
	button.add_theme_color_override("font_focus_color", PAPER)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	panel.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	if Controls.matches(event, &"cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif Controls.matches(event, &"fullscreen"):
		get_viewport().set_input_as_handled()
		fullscreen_requested.emit()


func _request_title() -> void:
	if _confirming:
		closed.emit(true)
	else:
		_set_confirmation(true)


func _back() -> void:
	if _confirming:
		_set_confirmation(false)
	else:
		closed.emit(false)


func _set_confirmation(enabled: bool) -> void:
	_confirming = enabled
	_heading.text = Copy.CONFIRM if enabled else Copy.TITLE
	_warning.visible = enabled
	_resume.text = Copy.STAY if enabled else Copy.RESUME
	_resume.grab_focus()
