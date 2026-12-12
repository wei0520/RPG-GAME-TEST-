extends Control

signal closed

class Line:
	var speaker: String
	var text: String
	var portrait: Texture2D

	func _init(who: String, words: String, picture: Texture2D = null) -> void:
		speaker = who
		text = words
		portrait = picture


const CHARACTERS_PER_SECOND := 32.0
const FRAME_HEIGHT := 158.0
const FRAME_BOTTOM := 29.0
const PORTRAIT_INSET := Vector2(16.0, 12.0)
const PORTRAIT_MAX_WIDTH := 172.0

var _frame := Control.new()
var _portrait := TextureRect.new()
var _speaker := Label.new()
var _body := Label.new()
var _hint := Label.new()
var _lines: Array[Line] = []
var _line_index := 0
var _revealed := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.name = "DialogueFrame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	_portrait.name = "Portrait"
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_frame.add_child(_portrait)

	_speaker.name = "Speaker"
	_speaker.theme_type_variation = &"JourneyHeading"
	_prepare_label(_speaker, 24, Color("#dedede"))
	_body.name = "Line"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prepare_label(_body, 23, Color("#ededed"))
	_hint.name = "AdvanceHint"
	_hint.text = "E／空白鍵／點擊"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prepare_label(_hint, 14, Color("#b0b0b0"))
	resized.connect(_layout)
	_layout()
	hide()
	set_process(false)
	set_process_input(false)


func show_lines(lines: Array[Line]) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_line_index = 0
	show()
	set_process_input(true)
	_show_line()


func _prepare_label(label: Label, font_size: int, ink: Color) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", ink)
	label.add_theme_font_size_override("font_size", font_size)
	_frame.add_child(label)


func _layout() -> void:
	var width := minf(868.0, size.x - 48.0)
	if width < 290.0:
		return
	_frame.position = Vector2((size.x - width) * .5, size.y - FRAME_HEIGHT - FRAME_BOTTOM)
	_frame.size = Vector2(width, FRAME_HEIGHT)
	var text_left := 26.0
	_portrait.visible = _portrait.texture != null
	if _portrait.visible:
		var aspect := float(_portrait.texture.get_width()) / _portrait.texture.get_height()
		var available_height := maxf(1.0, size.y - FRAME_BOTTOM - PORTRAIT_INSET.y * 2.0)
		var portrait_width := minf(minf(PORTRAIT_MAX_WIDTH, width * .30), available_height * aspect)
		_portrait.size = Vector2(portrait_width, portrait_width / aspect)
		_portrait.position = Vector2(PORTRAIT_INSET.x, FRAME_HEIGHT - PORTRAIT_INSET.y - _portrait.size.y)
		text_left = _portrait.position.x + _portrait.size.x + 22.0
	var body_width := width - text_left - 31.0
	_speaker.position = Vector2(text_left, 15)
	_speaker.size = Vector2(body_width, 32)
	_body.position = Vector2(text_left, 53)
	_body.size = Vector2(body_width, 66)
	_hint.position = Vector2(text_left, 124)
	_hint.size = Vector2(body_width - 15, 22)
	_frame.queue_redraw()


func _show_line() -> void:
	var line := _lines[_line_index]
	_speaker.text = line.speaker
	if _portrait.texture != line.portrait:
		_portrait.texture = line.portrait
		_layout()
	_body.text = line.text
	_body.visible_characters = 0
	_revealed = 0.0
	set_process(true)
	_frame.queue_redraw()


func _process(delta: float) -> void:
	_revealed += delta * CHARACTERS_PER_SECOND
	var length := _body.text.length()
	_body.visible_characters = mini(floori(_revealed), length)
	if _body.visible_characters == length:
		_finish_line()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if key == KEY_ESCAPE:
			_close()
		else:
			_advance()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		var portrait_hit := Rect2(_frame.position + _portrait.position, _portrait.size)
		if _frame.get_rect().has_point(event.position) or (_portrait.visible and portrait_hit.has_point(event.position)):
			_advance()


func _advance() -> void:
	if _body.visible_characters < _body.text.length():
		_finish_line()
	elif _line_index + 1 < _lines.size():
		_line_index += 1
		_show_line()
	else:
		_close()


func _finish_line() -> void:
	_body.visible_characters = _body.text.length()
	set_process(false)
	_frame.queue_redraw()


func _close() -> void:
	hide()
	set_process(false)
	set_process_input(false)
	closed.emit()


func _draw_frame() -> void:
	var extent := _frame.size
	var bounds := Rect2(Vector2.ZERO, extent)
	_frame.draw_rect(Rect2(Vector2(0, 5), extent), Color.BLACK)
	_frame.draw_rect(bounds, Color("#171717"))
	_frame.draw_rect(bounds.grow(-.55), Color("#868686"), false, 1.1)
	_frame.draw_rect(bounds.grow(-5.0), Color("#363636"), false, 1.0)
	if _portrait.visible:
		var portrait_bounds := _portrait.get_rect()
		_frame.draw_rect(Rect2(portrait_bounds.position + Vector2(0, 3), portrait_bounds.size).grow(2.0), Color("#080808"))
		_frame.draw_rect(portrait_bounds.grow(1.0), Color("#535353"))
	_frame.draw_line(Vector2(_speaker.position.x, 45), Vector2(extent.x - 31, 45), Color("#343434"), 1.0)
	if not is_processing():
		var arrow := Vector2(extent.x - 26, 133)
		_frame.draw_polyline(PackedVector2Array([arrow + Vector2(-3, -4), arrow + Vector2(2, 0),
			arrow + Vector2(-3, 4)]), Color("#cfcfcf"), 1.4, true)
