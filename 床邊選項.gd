extends Control

const Copy = preload("res://文字/選單與序章文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal closed

const QUESTION := Copy.Bed.SLEEP
const TOO_EARLY := Copy.Bed.TOO_EARLY
const ANSWERS := [Copy.Bed.YES, Copy.Bed.NO]
const ROW_HEIGHT := 43.0

var _panel := Control.new()
var _selected := 0
var _notice := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	resized.connect(_layout)
	set_process_input(false)
	hide()


func ask() -> void:
	_notice = false
	_selected = 0
	_layout()
	show()
	set_process_input(true)


func _layout() -> void:
	_panel.size = Vector2(minf(396, maxf(280, size.x - 40)), 104 if _notice else 194)
	_panel.position = Vector2((size.x - _panel.size.x) * .5, minf(size.y * .61, size.y - _panel.size.y - 24)).round()
	_panel.queue_redraw()


func _answer(index: int) -> void:
	if not _notice and index == 0:
		# 序章剛起床，只給提示，不推進時間。
		_notice = true
		_layout()
		return
	set_process_input(false)
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not Controls.key_press(event):
		return
	var choice := Controls.choice(event, ANSWERS.size())
	if Controls.matches(event, &"cancel"):
		_answer(1)
	elif Controls.confirms_dialogue(event):
		_answer(_selected)
	elif Controls.matches(event, &"move_up") or Controls.matches(event, &"move_down"):
		if not _notice:
			_selected = 1 - _selected
			_panel.queue_redraw()
	elif choice >= 0:
		_answer(choice)
	else:
		return
	get_viewport().set_input_as_handled()


func _row(index: int) -> Rect2:
	return Rect2(18, 65 + index * ROW_HEIGHT, _panel.size.x - 36, ROW_HEIGHT)


func _gui_input(event: InputEvent) -> void:
	var click := Controls.primary(event)
	if Controls.secondary(event):
		accept_event()
		_answer(1)
		return
	if not (event is InputEventMouseMotion or click):
		return
	if _notice:
		if click:
			accept_event()
			_answer(1)
		return
	for i in ANSWERS.size():
		if _row(i).has_point(event.position - _panel.position):
			_selected = i
			_panel.queue_redraw()
			if click:
				accept_event()
				_answer(i)
			return


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .17))


func _draw_panel() -> void:
	var box := Rect2(Vector2.ZERO, _panel.size)
	var width := box.size.x
	var font := get_theme_default_font()
	var title := get_theme_font("font", "JourneyHeading")
	var ink := Ui.BED_PANEL
	_panel.draw_rect(Rect2(Vector2(0, 4), box.size).grow(3), Color(0, 0, 0, .65))
	_panel.draw_rect(box, ink)
	_panel.draw_rect(box.grow(-.5), Ui.BED_EDGE, false, 1.0)
	_panel.draw_rect(box.grow(-4.5), Ui.BED_INNER, false, 1.0)
	for x: float in [5.0, width - 5]:
		for y: float in [5.0, box.end.y - 5]:
			_panel.draw_rect(Rect2(x - 1.5, y - 1.5, 3, 3), Ui.DIALOGUE_ACCENT)
	# 月牙與細星，和對話欄共用深色底及暖白字。
	var text := TOO_EARLY if _notice else QUESTION
	var start := (width - title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x - 38) * .5
	var moon := Vector2(start + 10, 35)
	_panel.draw_circle(moon, 10, Ui.DIALOGUE_ACCENT, true, -1, true)
	_panel.draw_circle(moon + Vector2(5, -4), 9, ink, true, -1, true)
	_panel.draw_line(moon + Vector2(9, -9), moon + Vector2(9, -3), Ui.DIALOGUE_ACCENT)
	_panel.draw_line(moon + Vector2(6, -6), moon + Vector2(12, -6), Ui.DIALOGUE_ACCENT)
	_panel.draw_string(title, Vector2(start + 38, 44), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Ui.DIALOGUE_TEXT)
	_panel.draw_line(Vector2(18, 59), Vector2(width - 18, 59), Ui.BED_DIVIDER)
	if not _notice:
		for i in ANSWERS.size():
			var row := _row(i)
			var p := row.position
			var selected := i == _selected
			if selected:
				_panel.draw_rect(row.grow(-2), Ui.BED_FOCUS)
				_panel.draw_rect(Rect2(p + Vector2(2, 4), Vector2(2, ROW_HEIGHT - 8)), Ui.DIALOGUE_ACCENT)
				_panel.draw_colored_polygon(PackedVector2Array([
					p + Vector2(18, 15), p + Vector2(26, 21), p + Vector2(18, 27)
				]), Ui.DIALOGUE_ACCENT)
			_panel.draw_string(title, p + Vector2(41, 29), ANSWERS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 23,
				Ui.DIALOGUE_TEXT if selected else Ui.BED_TEXT)
	var hint := Controls.hint(Copy.Bed.CONTINUE) if _notice else Controls.hint(Copy.Bed.CONFIRM)
	_panel.draw_string(font, Vector2(0, box.end.y - 16), hint, HORIZONTAL_ALIGNMENT_CENTER,
		width, 14, Ui.BED_HINT)
