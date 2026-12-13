extends Control

signal submitted(character_name: String, weapon: int)
signal back_requested

const Rules = preload("res://遊戲數值.gd")
const Candle = preload("res://燭光.gdshader")
const LineArt = preload("res://角色白描.gd")
const Landscape = preload("res://素材/河谷遠景.png")
const OpeningStory = preload("res://開場劇情.gd")
const CandleBlow = preload("res://素材/序章/吹熄蠟燭.wav")
# 從吹熄蠟燭.wav 量得的起聲、音量峰值與收尾位置。
const PUFF_ONSET := .120
const PUFF_PEAK := .203
const PUFF_TAIL := .278
const PAPER := Color("#f2e2c5")
const GOLD := Color("#e3b776")
const MUTED := Color("#b9a48b")
const DIM := Color("#64503d")
const NAME_INK := Color("#141413")
const NAME_EDGE := Color("#8a765e")
const NAME_ACCENT := Color("#cbb99a")
const NAME_TEXT := Color("#eeeae3")
const NAME_QUIET := Color("#a9a39b")
const NAME_STRIP := Rect2(183, 260, 374, 60)
const WEAPON_REST_Y := 272.0
const WEAPON_TRAVEL := 43.0
const WEAPONS := [
	["大劍", "普通攻擊・重擊"],
	["弓", "普通射擊・狙擊"],
	["法杖", "魔力彈・每發消耗 5 魔力"],
]

enum Page { INTRO, NAME, TRANSITION, WEAPON }

var character_name := ""
var weapon := 0
var play_intro := false

var _page := Page.INTRO
var _candle := ShaderMaterial.new()
var _layout: Control
var _name: LineEdit
var _previous_weapon: Button
var _next_weapon: Button
var _weapon_presenter: Control
var _weapon_stage: Control
var _weapon_name: Label
var _weapon_description: Label
var _weapon_position: Label
var _weapon_ripples: Node2D
var _ripple_progress := 1.0
var _continue: Button
var _name_next: Button
var _name_back: Button
var _weapon_back: Button
var _name_area: Control
var _weapon_area: Control
var _story_seen := false
var people := preload("res://NPC/人物紀錄.gd").new()
var _candle_breath: AudioStreamPlayer
var _candle_strip: Node2D
var _breath_time := 0.0
var _output_latency := 0.0


func _ready() -> void:
	set_process(false)
	var backdrop := ColorRect.new()
	backdrop.name = "CandleScene"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_candle.shader = Candle
	_candle.set_shader_parameter("landscape_ink", Landscape)
	backdrop.material = _candle
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_resize_scene)
	_resize_scene()

	_layout = Control.new()
	_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layout)
	_layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_layout.offset_left = -370
	_layout.offset_top = -360
	_layout.offset_right = 370
	_layout.offset_bottom = 360
	_build_name_page()
	_build_weapon_page()
	_weapon_area.hide()
	_set_weapon_enabled(false)

	if play_intro:
		_show_intro()
	else:
		_set_light(1.0)
		_set_descent(1.0)
		_enable_name()


func _build_name_page() -> void:
	_name_area = Control.new()
	_name_area.name = "NamePage"
	_name_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_name_area)
	var caption := _label(_name_area, "角色名稱", Vector2(NAME_STRIP.position.x, 208), NAME_STRIP.size.x, 29, NAME_TEXT)
	caption.theme_type_variation = &"JourneyHeading"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_name = LineEdit.new()
	_name.name = "CharacterName"
	_name.text = "" if character_name == "旅人" else character_name
	_name.placeholder_text = "旅人"
	_name.max_length = Rules.NAME_LIMIT
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = NAME_STRIP.position
	_name.size = NAME_STRIP.size
	_name.add_theme_font_size_override("font_size", 25)
	_name.add_theme_color_override("font_color", NAME_TEXT)
	_name.add_theme_color_override("font_placeholder_color", NAME_QUIET)
	_name.add_theme_color_override("caret_color", NAME_ACCENT)
	_name.add_theme_color_override("selection_color", Color("#604f3c"))
	_name.add_theme_stylebox_override("normal", _surface(Color(NAME_INK, .96), NAME_EDGE))
	_name.add_theme_stylebox_override("focus", _focus_ring(NAME_ACCENT, 2.0))
	_name.text_submitted.connect(func(_value: String): _confirm_name())
	_name_area.add_child(_name)
	var etching := Control.new()
	etching.name = "NameStripEtching"
	etching.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_child(etching)
	etching.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	etching.draw.connect(func(): _draw_name_etching(etching, Rect2(Vector2.ZERO, etching.size)))
	var default_note := _label(_name_area, "可留空，預設為旅人",
		Vector2(NAME_STRIP.position.x, 334), NAME_STRIP.size.x, 16, NAME_QUIET)
	default_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_name_back = _action(_name_area, "CreationBack", "‹　返回主畫面",
		Vector2(NAME_STRIP.position.x, 383), Vector2(132, 40), false,
		func(): back_requested.emit())
	_name_next = _action(_name_area, "NameContinue", "確認名字　›",
		Vector2(NAME_STRIP.end.x - 149.0, 383), Vector2(149, 40), true, _confirm_name)
	_name.focus_next = _name.get_path_to(_name_next)
	_name_next.focus_next = _name_next.get_path_to(_name_back)
	_name_back.focus_next = _name_back.get_path_to(_name)


func _build_weapon_page() -> void:
	_weapon_area = Control.new()
	_weapon_area.name = "WeaponPage"
	_weapon_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_weapon_area)
	var heading := _label(_weapon_area, "選擇起始武器", Vector2(0, 109), 740, 24, MUTED)
	heading.theme_type_variation = &"JourneyHeading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_weapon_ripples = Node2D.new()
	_weapon_ripples.name = "WeaponRipples"
	_weapon_ripples.position = Vector2(370, 374)
	_weapon_area.add_child(_weapon_ripples)
	_weapon_ripples.draw.connect(_draw_weapon_ripples)

	_weapon_presenter = Control.new()
	_weapon_presenter.name = "WeaponPresentation"
	_weapon_presenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_area.add_child(_weapon_presenter)
	_weapon_stage = Control.new()
	_weapon_stage.name = "WeaponStage"
	_weapon_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_stage.position = Vector2(370, WEAPON_REST_Y)
	_weapon_stage.scale = Vector2.ONE * 1.65
	_weapon_presenter.add_child(_weapon_stage)
	_weapon_stage.draw.connect(_draw_weapon)

	_weapon_name = _label(_weapon_presenter, "", Vector2(0, 377), 740, 46, PAPER)
	_weapon_name.name = "WeaponName"
	_weapon_name.theme_type_variation = &"JourneyHeading"
	_weapon_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_description = _label(_weapon_presenter, "", Vector2(0, 439), 740, 18, MUTED)
	_weapon_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_position = _label(_weapon_area, "", Vector2(312, 481), 116, 16, MUTED)
	_weapon_position.name = "WeaponPosition"
	_weapon_position.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_previous_weapon = _weapon_arrow("WeaponPrevious", -1, Vector2(208, 245), "上一把武器（←）")
	_next_weapon = _weapon_arrow("WeaponNext", 1, Vector2(480, 245), "下一把武器（→）")
	_weapon_back = _action(_weapon_area, "WeaponBack", "‹　返回取名", Vector2(108, 508), Vector2(148, 42), false, _return_to_name)
	_continue = _action(_weapon_area, "CreationContinue", "前往練習場　›", Vector2(454, 508), Vector2(178, 42), true, _submit)
	var actions := [_continue, _previous_weapon, _next_weapon, _weapon_back]
	for index in range(actions.size()):
		var button: Button = actions[index]
		button.focus_next = button.get_path_to(actions[(index + 1) % actions.size()])
		button.focus_previous = button.get_path_to(actions[posmod(index - 1, actions.size())])
	_show_weapon(weapon)


func _weapon_arrow(key: String, direction: int, at: Vector2, hint: String) -> Button:
	var button := Button.new()
	button.name = key
	button.position = at
	button.size = Vector2(52, 54)
	button.tooltip_text = hint
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _surface(Color("#2b2117"), Color("#8b6a46")))
	button.add_theme_stylebox_override("pressed", _surface(Color("#37261a"), GOLD))
	button.add_theme_stylebox_override("focus", _focus_ring())
	button.draw.connect(func():
		var center := button.size * 0.5
		var front := Vector2(6.0 * direction, 0.0)
		var tail := Vector2(-5.0 * direction, 11.0)
		button.draw_polyline(PackedVector2Array([center + Vector2(tail.x, -tail.y), center + front, center + tail]),
			Color("#856b52") if button.disabled else GOLD, 1.8, true)
	)
	button.pressed.connect(_cycle_weapon.bind(direction))
	_weapon_area.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	if not _weapon_area or not _weapon_area.visible or not event is InputEventKey:
		return
	if not event.pressed or event.keycode not in [KEY_LEFT, KEY_RIGHT]:
		return
	get_viewport().set_input_as_handled()
	if not event.echo:
		_cycle_weapon(-1 if event.keycode == KEY_LEFT else 1)


func _show_intro() -> void:
	_set_light(0.0)
	_set_descent(0.0)
	_set_name_enabled(false)
	_name_area.modulate.a = 0.0
	_name_area.hide()
	var film := create_tween()
	film.tween_interval(0.22)
	film.tween_method(_set_light, 0.0, 1.0, 1.68)
	film.tween_interval(0.28)
	film.tween_method(_set_descent, 0.0, 1.0, 0.94).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_callback(_name_area.show)
	film.tween_property(_name_area, "modulate:a", 1.0, 0.45)
	film.tween_callback(_enable_name)


func _set_name_enabled(enabled: bool) -> void:
	_name.editable = enabled
	_name_next.disabled = not enabled
	_name_back.disabled = not enabled


func _set_weapon_enabled(enabled: bool) -> void:
	_previous_weapon.disabled = not enabled
	_next_weapon.disabled = not enabled
	_weapon_back.disabled = not enabled
	_continue.disabled = not enabled


func _enable_name() -> void:
	_page = Page.NAME
	_set_name_enabled(true)
	_name.grab_focus()


func _confirm_name() -> void:
	if _page != Page.NAME:
		return
	_page = Page.TRANSITION
	var text := _name.text.strip_edges()
	var strip := Node2D.new()
	strip.name = "NameTear"
	var half := _name.size / 2.0
	var origin := _name_area.position + _name.position + half
	strip.position = origin
	_layout.add_child(strip)
	_name.release_focus()
	_name.hide()
	_set_name_enabled(false)

	var seam := PackedVector2Array([
		Vector2(-3, -half.y), Vector2(-9, -25), Vector2(-1, -18), Vector2(3, -13),
		Vector2(-4, -7), Vector2(4, 0), Vector2(0, 9), Vector2(7, 14),
		Vector2(3, 22), Vector2(11, half.y),
	])
	var left := PackedVector2Array([Vector2(-half.x, -half.y)])
	left.append_array(seam)
	left.append(Vector2(-half.x, half.y))
	var right := PackedVector2Array([Vector2(half.x, half.y), Vector2(half.x, -half.y)])
	right.append_array(seam)
	var label := "旅人" if text.is_empty() else text
	var first := _tear_piece(strip, left, label, half)
	var second := _tear_piece(strip, right, label, half)
	var edge := Node2D.new()
	strip.add_child(edge)
	var rip: Array[float] = [0.0]
	edge.draw.connect(func():
		_draw_tear_front(edge, seam, rip[0])
	)

	var tear := create_tween()
	tear.tween_property(strip, "scale", Vector2(1.035, .95), .29).set_trans(Tween.TRANS_SINE)
	tear.parallel().tween_property(strip, "position", origin + Vector2(1, -3), .29)
	tear.parallel().tween_property(_name_area, "modulate:a", 0.0, .26)
	tear.tween_callback(_name_area.hide)

	var hinge := seam[seam.size() - 1]
	tear.tween_method(func(progress: float):
		rip[0] = progress
		var bend := smoothstep(.0, 1.0, progress)
		_fold_tear_piece(first, hinge, -.067 * bend)
		_fold_tear_piece(second, hinge, .094 * bend)
		edge.queue_redraw()
	, 0.0, 1.0, .53).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tear.tween_property(first, "position", Vector2(-76, 18), .21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tear.parallel().tween_property(second, "position", Vector2(89, -18), .21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tear.parallel().tween_property(first, "rotation", -.187, .21)
	tear.parallel().tween_property(second, "rotation", .247, .21)
	tear.parallel().tween_property(edge, "modulate:a", 0.0, .10)
	tear.parallel().tween_property(strip, "scale", Vector2.ONE, .19)
	tear.parallel().tween_property(strip, "position", origin + Vector2(-2, 2), .21)

	tear.tween_property(first, "position", Vector2(-119, 99), .57).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tear.parallel().tween_property(second, "position", Vector2(127, 74), .57).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tear.parallel().tween_property(first, "rotation", -.42, .57)
	tear.parallel().tween_property(second, "rotation", .36, .57)
	tear.parallel().tween_property(first, "modulate:a", 0.0, .40).set_delay(.17)
	tear.parallel().tween_property(second, "modulate:a", 0.0, .32).set_delay(.25)
	tear.tween_callback(strip.queue_free)
	tear.tween_callback(_show_story.bind(label))
	if not _story_seen:
		_blow_out_candle(strip)


func _blow_out_candle(strip: Node2D) -> void:
	_candle_strip = strip
	_candle_breath = AudioStreamPlayer.new()
	_candle_breath.name = "CandleBreath"
	_candle_breath.stream = CandleBlow
	_candle_breath.finished.connect(_finish_candle_breath, CONNECT_ONE_SHOT)
	add_child(_candle_breath)
	_breath_time = 0.0
	_output_latency = AudioServer.get_output_latency()
	_candle_breath.play()
	set_process(true)


func _process(_delta: float) -> void:
	var time := _candle_breath.get_playback_position() + AudioServer.get_time_since_last_mix() - _output_latency
	_breath_time = maxf(_breath_time, time)
	_animate_candle_breath(_breath_time)


func _animate_candle_breath(time: float) -> void:
	_set_gust(smoothstep(PUFF_ONSET, PUFF_PEAK, time))
	_set_light(1.0 - smoothstep(PUFF_PEAK - .024, PUFF_TAIL, time))
	if is_instance_valid(_candle_strip):
		_candle_strip.modulate.a = 1.0 - smoothstep(PUFF_ONSET, PUFF_TAIL, time)


func _finish_candle_breath() -> void:
	set_process(false)
	_animate_candle_breath(PUFF_TAIL)
	_candle_breath.queue_free()
	_candle_breath = null
	_candle_strip = null


func _fold_tear_piece(piece: Polygon2D, hinge: Vector2, angle: float) -> void:
	piece.rotation = angle
	piece.position = hinge - hinge.rotated(angle)


func _draw_tear_front(edge: Node2D, seam: PackedVector2Array, progress: float) -> void:
	if progress <= 0.0:
		return
	var cursor := progress * (seam.size() - 1)
	var full := mini(floori(cursor), seam.size() - 2)
	var line := seam.slice(0, full + 1)
	var tip := seam[full].lerp(seam[full + 1], cursor - full)
	line.append(tip)
	edge.draw_polyline(line, Color("#080807"), 3.5, true)
	edge.draw_polyline(line, Color(NAME_ACCENT, .73), .85, true)
	for index in range(1, line.size() - 1):
		var fibre := line[index]
		var side := -1.0 if index % 2 == 0 else 1.0
		edge.draw_line(fibre, fibre + Vector2(side * (1.4 + index % 3), 1.7), Color(NAME_EDGE, .53), .8, true)
	edge.draw_circle(tip, 1.25, NAME_ACCENT, true, -1.0, true)


func _tear_piece(strip: Node2D, outline: PackedVector2Array, label: String, half: Vector2) -> Polygon2D:
	var piece := Polygon2D.new()
	piece.polygon = outline
	piece.color = NAME_INK
	piece.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	strip.add_child(piece)
	var ink := Node2D.new()
	piece.add_child(ink)
	var font := _name.get_theme_font("font")
	var font_size := _name.get_theme_font_size("font_size")
	ink.draw.connect(func():
		var strip_bounds := Rect2(-half, half * 2.0)
		ink.draw_rect(strip_bounds.grow(-0.5), NAME_EDGE, false, 1.0)
		_draw_name_etching(ink, strip_bounds)
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
		ink.draw_string(font, Vector2(-width / 2.0, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, NAME_TEXT)
	)
	return piece


func _draw_name_etching(canvas: CanvasItem, bounds: Rect2) -> void:
	var inner := bounds.grow(-4.0)
	canvas.draw_rect(inner, Color(NAME_EDGE, .32), false, 1.0)
	for y: float in [inner.position.y, inner.end.y]:
		canvas.draw_line(Vector2(inner.position.x, y), Vector2(inner.position.x + 17.0, y), Color(NAME_ACCENT, .53), 1.0)
		canvas.draw_line(Vector2(inner.end.x - 17.0, y), Vector2(inner.end.x, y), Color(NAME_ACCENT, .53), 1.0)
	for index in range(11):
		var x := bounds.position.x + 12.0 + fposmod(index * 91.0, bounds.size.x - 25.0)
		var y := bounds.position.y + (8.0 if index % 2 == 0 else bounds.size.y - 9.0)
		canvas.draw_line(Vector2(x, y), Vector2(x + 8.0 + index % 4 * 2.0, y + .4), Color(NAME_ACCENT, .11), .75, true)


func _show_story(player_name: String) -> void:
	if _story_seen:
		_reveal_weapon_page()
		return
	var story := OpeningStory.new()
	story.people = people
	story.player_name = player_name
	story.name = "OpeningStory"
	story.finished.connect(_leave_story.bind(story), CONNECT_ONE_SHOT)
	add_child(story)
	story.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _leave_story(story: Control) -> void:
	_story_seen = true
	_set_gust(0.0)
	_set_light(1.0)
	_reveal_weapon_page()
	var dissolve := create_tween().set_trans(Tween.TRANS_SINE)
	dissolve.tween_property(story, "modulate:a", 0.0, .75)
	dissolve.tween_callback(story.queue_free)


func _reveal_weapon_page() -> void:
	_weapon_area.modulate.a = 0.0
	_weapon_area.show()
	_lift_weapon(0.0)
	var reveal := create_tween()
	reveal.tween_property(_weapon_area, "modulate:a", 1.0, .50)
	reveal.parallel().tween_method(_lift_weapon, 0.0, 1.0, 1.15)
	reveal.tween_callback(_enable_weapon_page)


func _cycle_weapon(direction: int) -> void:
	if _page != Page.WEAPON:
		return
	_page = Page.TRANSITION
	_set_weapon_enabled(false)
	var next := posmod(weapon + direction, WEAPONS.size())
	var exchange := create_tween()
	exchange.tween_property(_weapon_stage, "position:y", WEAPON_REST_Y + WEAPON_TRAVEL, .32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	exchange.parallel().tween_property(_weapon_presenter, "modulate:a", 0.0, .29).set_delay(.03)
	exchange.tween_callback(_show_weapon.bind(next))
	exchange.tween_method(_lift_weapon, 0.0, 1.0, .79)
	exchange.tween_callback(_enable_weapon_page)


func _enable_weapon_page() -> void:
	_page = Page.WEAPON
	_set_weapon_enabled(true)
	_continue.grab_focus()


func _lift_weapon(progress: float) -> void:
	var lift := smoothstep(.02, .76, progress)
	var settle := smoothstep(.68, 1.0, progress)
	_weapon_stage.position.y = WEAPON_REST_Y + lerpf(WEAPON_TRAVEL, -3.0, lift) + 3.0 * settle
	_weapon_presenter.modulate.a = smoothstep(.05, .76, progress)
	_ripple_progress = progress
	_weapon_ripples.queue_redraw()


func _draw_weapon_ripples() -> void:
	var still := PackedVector2Array([Vector2(-47, 0), Vector2(-29, 2), Vector2(0, 3), Vector2(30, 2), Vector2(48, 0)])
	_weapon_ripples.draw_polyline(still, Color(0.70, 0.63, 0.48, .23), .85, true)
	for ring in range(3):
		var age := (_ripple_progress - float(ring) * .085) / .83
		if age <= 0.0 or age >= 1.0:
			continue
		var spread := 1.0 - pow(1.0 - age, 2.0)
		var width := lerpf(26.0 + float(ring) * 15.0, 163.0, spread)
		var height := lerpf(2.5, 12.0, spread)
		var opacity := smoothstep(0.0, .24, age) * (1.0 - smoothstep(.46, 1.0, age))
		var path := PackedVector2Array()
		for sample in range(65):
			var angle := float(sample) / 64.0 * TAU
			var local_wave := 1.0 + .038 * sin(angle * 5.0 + age * 3.8 + float(ring))
			path.append(Vector2(cos(angle) * width, sin(angle) * height) * local_wave)
		var tint := Color(0.68, 0.66, 0.53, opacity * .43)
		_weapon_ripples.draw_polyline(path, tint, 1.05, true)


func _return_to_name() -> void:
	if _page != Page.WEAPON:
		return
	_page = Page.TRANSITION
	_set_weapon_enabled(false)
	var return_film := create_tween()
	return_film.tween_property(_weapon_area, "modulate:a", 0.0, 0.22)
	return_film.tween_callback(_weapon_area.hide)
	return_film.tween_callback(func():
		_name.show()
		_name_area.show()
		_name_area.modulate.a = 0.0
	)
	return_film.tween_property(_name_area, "modulate:a", 1.0, 0.32)
	return_film.tween_callback(_enable_name)


func _set_light(value: float) -> void:
	_candle.set_shader_parameter("ignition", value)


func _set_gust(value: float) -> void:
	_candle.set_shader_parameter("gust", value)


func _set_descent(value: float) -> void:
	_candle.set_shader_parameter("descent", value)


func _resize_scene() -> void:
	_candle.set_shader_parameter("aspect_ratio", size.x / maxf(size.y, 1.0))


func _show_weapon(choice: int) -> void:
	weapon = clampi(choice, 0, WEAPONS.size() - 1)
	_weapon_name.text = WEAPONS[weapon][0]
	_weapon_description.text = WEAPONS[weapon][1]
	_weapon_position.text = "%d / %d" % [weapon + 1, WEAPONS.size()]
	_weapon_stage.queue_redraw()


func _submit() -> void:
	if _page == Page.WEAPON and not _continue.disabled:
		_page = Page.TRANSITION
		_set_weapon_enabled(false)
		submitted.emit(_name.text.strip_edges(), weapon)


func _draw_weapon() -> void:
	var edge := Color("#ddae72")
	var wood := Color("#735035")
	match weapon:
		0: LineArt.weapon_icon(_weapon_stage, weapon, Vector2.ZERO, 1.0, edge, Color("#685b4e"), Color("#ad9b83"))
		1: LineArt.weapon_icon(_weapon_stage, weapon, Vector2.ZERO, 1.0, edge, wood, Color("#bf8756"))
		2: LineArt.weapon_icon(_weapon_stage, weapon, Vector2.ZERO, 1.0, edge, wood, Color("#a4b7a2"))


func _action(area: Control, key: String, title: String, at: Vector2, dimensions: Vector2, primary: bool,
		action: Callable) -> Button:
	var button := Button.new()
	button.name = key
	button.text = title
	button.position = at
	button.size = dimensions
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if area == _name_area:
		button.theme_type_variation = &"FieldPrimary" if primary else &"FieldCommand"
		button.add_theme_font_size_override("font_size", 17)
		button.add_theme_stylebox_override("focus", _focus_ring(NAME_ACCENT, 2.0))
	else:
		button.theme_type_variation = &"JourneyCommand"
		button.add_theme_color_override("font_color", PAPER)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_disabled_color", Color("#9b8063"))
		button.add_theme_stylebox_override("normal", _surface(Color("#5a3b22") if primary else Color("#15100d"),
			Color("#cb9557") if primary else DIM))
		button.add_theme_stylebox_override("hover", _surface(Color("#764d2d") if primary else Color("#281c15"), GOLD))
		button.add_theme_stylebox_override("pressed", _surface(Color("#352217"), GOLD))
		button.add_theme_stylebox_override("disabled", _surface(Color("#21160f"), Color("#5e4631")))
		button.add_theme_stylebox_override("focus", _focus_ring())
	button.pressed.connect(action)
	area.add_child(button)
	return button


func _label(parent: Control, value: String, at: Vector2, width: float, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = at
	label.size.x = width
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _focus_ring(tint := GOLD, margin := 3.0) -> StyleBoxFlat:
	var ring := _surface(Color.TRANSPARENT, tint)
	ring.draw_center = false
	ring.set_expand_margin_all(margin)
	return ring


func _surface(fill: Color, stroke: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 15
	style.content_margin_right = 15
	return style
