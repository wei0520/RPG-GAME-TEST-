extends Control
const Ui = preload("res://共用/介面主題.gd")
const Copy = preload("res://文字/選單與序章文字.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal closed
signal expression_changed(expression: String)

const Flow = preload("res://NPC/對話流程.gd")
const Portrait = preload("res://NPC/立繪框.gd")
const FRAME_HEIGHT := 158.0
const FRAME_BOTTOM := 29.0
const PORTRAIT_INSET := Vector2(16.0, 12.0)
const PORTRAIT_MAX_WIDTH := 172.0
const CHOICE_HEIGHT := 42.0

var _frame := Control.new()
var _portrait := Portrait.new()
var _speaker := Label.new()
var _body := Label.new()
var _hint := Label.new()
var _history_button := Button.new()
var _choices := Control.new()
var _history := Panel.new()
var _shade := ColorRect.new()
var _log := RichTextLabel.new()
var _selected := 0
var _flow: Flow
var _line_index: int:
	get: return _flow.index
var _wait := 0.0
var _interval := 0.0
var _shown_mood := ""
var _gift := preload("res://共用/劇情贈禮.gd").new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.name = "DialogueFrame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	_portrait.name = "Portrait"
	_frame.add_child(_portrait)
	_speaker.name = "Speaker"
	_speaker.theme_type_variation = &"JourneyHeading"
	_prepare_label(_speaker, 24, Ui.DIALOGUE_NAME)
	_body.name = "Line"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prepare_label(_body, 23, Ui.DIALOGUE_BODY)
	_hint.name = "AdvanceHint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prepare_label(_hint, 14, Ui.DIALOGUE_HINT)
	_history_button.flat = true
	_history_button.text = Controls.hint(Copy.Dialogue.HISTORY_KEY)
	_history_button.focus_mode = Control.FOCUS_NONE
	_history_button.add_theme_font_size_override("font_size", 14)
	_history_button.add_theme_color_override("font_color", Ui.DIALOGUE_HINT)
	_history_button.pressed.connect(_toggle_history)
	_frame.add_child(_history_button)
	_choices.name = "Choices"
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.draw.connect(_draw_choices)
	add_child(_choices)
	_choices.hide()
	_build_history()
	add_child(_gift)
	_gift.accepted.connect(_receive_gift)
	resized.connect(_layout)
	_layout()
	hide()
	set_process(false)
	set_process_input(false)


func _build_history() -> void:
	_shade.color = Color(0, 0, 0, .74)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.hide()
	_history.name = "History"
	var surface := StyleBoxFlat.new()
	surface.bg_color = Ui.HISTORY_PANEL
	surface.border_color = Ui.DIALOGUE_EDGE
	surface.set_border_width_all(1)
	_history.add_theme_stylebox_override("panel", surface)
	add_child(_history)
	var heading := Label.new()
	heading.theme_type_variation = &"JourneyHeading"
	heading.text = Copy.Dialogue.HISTORY_TITLE
	heading.add_theme_font_size_override("font_size", 24)
	heading.position = Vector2(30, 16)
	_history.add_child(heading)
	var back := Button.new()
	back.text = Controls.hint(Copy.Dialogue.HISTORY_BACK)
	back.flat = true
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_toggle_history)
	_history.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -140
	back.offset_top = 14
	back.offset_right = -16
	back.offset_bottom = 52
	_history.add_child(_log)
	_log.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_log.offset_left = 30
	_log.offset_top = 68
	_log.offset_right = -24
	_log.offset_bottom = -24
	_log.add_theme_font_size_override("normal_font_size", 19)
	_log.add_theme_constant_override("line_separation", 10)
	_log.scroll_following = true
	_history.hide()


func _toggle_history() -> void:
	_history.visible = not _history.visible
	_shade.visible = _history.visible
	_frame.visible = not _history.visible
	if _history.visible:
		var lines := _flow.journal.history.duplicate()
		if is_processing() and _body.visible_characters > 0:
			lines.append({"speaker": _speaker.text, "words": _body.text.left(_body.visible_characters), "speaker_id": _flow.speaker_id()})
		_log.clear()
		for index in lines.size():
			var item: Dictionary = lines[index]
			if index > 0:
				_log.newline()
			_log.push_color(Ui.HISTORY_PLAYER if item.speaker_id.is_empty() else Ui.HISTORY_NPC)
			_log.add_text(item.speaker)
			_log.pop()
			_log.add_text("　" + item.words)
		_log.scroll_to_line.call_deferred(maxi(0, _log.get_line_count() - 1))


func show_dialogue(flow: Flow) -> void:
	if flow.line.is_empty():
		closed.emit()
		return
	_flow = flow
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
		# 表情圖外框相同，保留原比例，切換時不移動姓名和文字。
		var aspect := 172.0 / 199.0
		var available_height := maxf(1.0, size.y - FRAME_BOTTOM - PORTRAIT_INSET.y * 2.0)
		var portrait_width := minf(minf(PORTRAIT_MAX_WIDTH, width * .30), available_height * aspect)
		_portrait.size = Vector2(portrait_width, portrait_width / aspect)
		_portrait.position = Vector2(PORTRAIT_INSET.x, FRAME_HEIGHT - PORTRAIT_INSET.y - _portrait.size.y)
		text_left = _portrait.position.x + _portrait.size.x + 22.0
	var body_width := width - text_left - 31.0
	_speaker.position = Vector2(text_left, 15)
	_speaker.size = Vector2(body_width, 32)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _speaker.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	_body.position = Vector2(text_left, 53)
	_body.size = Vector2(body_width, 66)
	_history_button.position = Vector2(text_left - 7, 120)
	_history_button.size = Vector2(63, 28)
	_hint.position = Vector2(text_left + 72, 124)
	_hint.size = Vector2(body_width - 87, 22)
	_history.size = Vector2(width, minf(524, size.y - 72))
	_history.position = (size - _history.size) * .5
	if _choices.visible:
		_choices.size = Vector2(minf(344, width - 12), 12 + CHOICE_HEIGHT * _flow.options().size())
		_choices.position = _frame.position + Vector2(width - _choices.size.x, -_choices.size.y - 10)
	_frame.queue_redraw()


func _show_line() -> void:
	_speaker.text = _flow.speaker()
	_body.text = _flow.words(_flow.line)
	_body.visible_characters = 0
	var mood := _flow.expression()
	var picture := _flow.picture()
	# 同一個情緒換句時，只換文字，眨眼、呼吸和場景動作照常進行。
	if mood != _shown_mood or picture != _portrait.texture:
		_portrait.present(picture, _flow.npc.portrait_motion, mood)
	if mood != _shown_mood:
		_shown_mood = mood
		expression_changed.emit(mood)
	_layout()
	_interval = 1.0 / clampf(float(_flow.line.get("字速", 22.0)), 4.0, 80.0)
	_wait = maxf(0.0, float(_flow.line.get("開口前停頓", 0.0)))
	_hint.text = Controls.hint(Copy.Dialogue.NEXT_LINE)
	set_process(true)
	_frame.queue_redraw()


func _process(delta: float) -> void:
	if _history.visible:
		return
	_wait -= delta
	while _wait <= 0 and _body.visible_characters < _body.text.length():
		var i := _body.visible_characters
		var c := _body.text[i]
		# 中文刪節號兩字一組，逐字顯示與回看紀錄都不拆開。
		var count := 2 if c == "…" and _body.text.substr(i, 2) == "……" else 1
		_body.visible_characters += count
		_wait += _interval * count
		if i + count < _body.text.length() and c != _body.text[i + count]:
			match c:
				"…": _wait += .26
				"。", "！", "？": _wait += .18
				"，": _wait += .13
				"、": _wait += .07
	if _body.visible_characters == _body.text.length():
		_finish_line()


func _input(event: InputEvent) -> void:
	if not Controls.key_press(event):
		return
	var confirm := Controls.confirms_dialogue(event)
	if _gift.visible:
		if confirm:
			_gift.confirm()
		get_viewport().set_input_as_handled()
		return
	var cancel := Controls.matches(event, &"cancel")
	if Controls.matches(event, &"history") or (_history.visible and cancel):
		_toggle_history()
	elif _history.visible:
		var down := Controls.matches(event, &"history_down")
		if not down and not Controls.matches(event, &"history_up"):
			return
		_log.get_v_scroll_bar().value += (1 if down else -1) * 68
	elif cancel:
		_close()
	elif _choices.visible:
		var count := _flow.options().size()
		var choice := Controls.choice(event, count)
		var up := Controls.matches(event, &"move_up")
		if up or Controls.matches(event, &"move_down"):
			_selected = posmod(_selected + (-1 if up else 1), count)
			_choices.queue_redraw()
		elif choice >= 0:
			_choose(choice)
		elif confirm:
			_choose(_selected)
		else:
			return
	elif confirm:
		_advance()
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if _gift.visible:
		if Controls.primary(event):
			accept_event()
			_gift.confirm()
		return
	if _history.visible:
		return
	var click: bool = Controls.primary(event)
	if _choices.visible and (click or event is InputEventMouseMotion) and _choices.get_rect().has_point(event.position):
		var index := floori((event.position.y - _choices.position.y - 6) / CHOICE_HEIGHT)
		if index >= 0 and index < _flow.options().size():
			_selected = index
			_choices.queue_redraw()
			if click:
				accept_event()
				_choose(index)
		return
	if click:
		accept_event()
		var portrait_hit := Rect2(_frame.position + _portrait.position, _portrait.size)
		if not _choices.visible and (_frame.get_rect().has_point(event.position) or (_portrait.visible and portrait_hit.has_point(event.position))):
			_advance()


var advance_locked := false

func _advance() -> void:
	if advance_locked: return
	if _gift.visible:
		_gift.confirm()
	elif is_processing():
		_finish_line()
	elif not _flow.options().is_empty():
		_selected = 0
		_hint.text = Controls.hint(Copy.Dialogue.ANSWER if _flow.options().size() == 1 else Copy.Dialogue.CHOOSE)
		_choices.show()
		_layout()
		_choices.queue_redraw()
		_frame.queue_redraw()
	elif _flow.has_gift_scene():
		_history_button.disabled = true
		_frame.create_tween().tween_property(_frame, "modulate:a", 0.0, .25)
		_gift.present(_flow.line["贈禮演出"], _flow.line["贈禮"])
	else:
		_next_line()


func _receive_gift() -> void:
	_history_button.disabled = false
	_frame.create_tween().tween_property(_frame, "modulate:a", 1.0, .28)
	_next_line()


func _next_line() -> void:
	if _flow.advance():
		_show_line()
	else:
		_close()


func _choose(index: int) -> void:
	_choices.hide()
	_flow.answer(index)
	if _flow.line.is_empty():
		_close()
		return
	_show_line()


func _finish_line() -> void:
	_body.visible_characters = _body.text.length()
	set_process(false)
	_flow.finish_line()
	if not _flow.options().is_empty():
		_hint.text = Controls.hint(Copy.Dialogue.ANSWER)
	_frame.queue_redraw()


func _close() -> void:
	_shown_mood = ""
	hide()
	_choices.hide()
	_history.hide()
	set_process(false)
	set_process_input(false)
	expression_changed.emit("")
	closed.emit()


func _draw_choices() -> void:
	if not _choices.visible:
		return
	var bounds := Rect2(Vector2.ZERO, _choices.size)
	_choices.draw_rect(bounds, Ui.CHOICE_PANEL)
	_choices.draw_rect(bounds.grow(-.5), Ui.DIALOGUE_EDGE, false, 1.0)
	var font := get_theme_default_font()
	var options := _flow.options()
	for i in options.size():
		var y := 6 + i * CHOICE_HEIGHT
		var focus := i == _selected
		if focus:
			_choices.draw_rect(Rect2(6, y, bounds.size.x - 12, CHOICE_HEIGHT), Ui.CHOICE_FOCUS)
			_choices.draw_rect(Rect2(6, y + 4, 2, CHOICE_HEIGHT - 8), Ui.CHOICE_ACCENT)
		_choices.draw_string(font, Vector2(21, y + 28), Controls.key_label("choice_%d" % (i + 1)) if i < 9 else str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, 22, 16, Ui.CHOICE_KEY)
		_choices.draw_string(font, Vector2(49, y + 28), _flow.words(options[i]),
			HORIZONTAL_ALIGNMENT_LEFT, bounds.size.x - 65, 19, Color.WHITE if focus else Ui.CHOICE_TEXT)


func _draw_frame() -> void:
	var extent := _frame.size
	var bounds := Rect2(Vector2.ZERO, extent)
	_frame.draw_rect(Rect2(Vector2(0, 5), extent), Color.BLACK)
	_frame.draw_rect(bounds, Ui.DIALOGUE_PANEL)
	_frame.draw_rect(bounds.grow(-.55), Ui.DIALOGUE_BORDER, false, 1.1)
	_frame.draw_rect(bounds.grow(-5.0), Ui.DIALOGUE_INNER, false, 1.0)
	if _portrait.visible:
		var portrait_bounds := _portrait.get_rect()
		_frame.draw_rect(Rect2(portrait_bounds.position + Vector2(0, 3), portrait_bounds.size).grow(2.0), Ui.BACKDROP)
		_frame.draw_rect(portrait_bounds.grow(1.0), Ui.PORTRAIT_BORDER)
		_frame.draw_rect(portrait_bounds, Ui.PORTRAIT_BG)
	if not _speaker.text.is_empty():
		_frame.draw_line(Vector2(_speaker.position.x, 45), Vector2(extent.x - 31, 45), Ui.DIVIDER, 1.0)
	if not is_processing() and not _choices.visible:
		var arrow := Vector2(extent.x - 26, 133)
		_frame.draw_polyline(PackedVector2Array([arrow + Vector2(-3, -4), arrow + Vector2(2, 0),
			arrow + Vector2(-3, 4)]), Ui.DIALOGUE_ARROW, 1.4, true)
