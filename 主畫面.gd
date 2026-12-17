extends Control

const Copy = preload("res://文字/選單與序章文字.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal started
signal fullscreen_requested

const Land = preload("res://素材/主畫面風景.png")
const Wordmark = preload("res://素材/魏碑遊戲標題.png")
const Wind = preload("res://主畫面風景動態.gdshader")
const Ink = preload("res://主畫面墨色.gdshader")
const Wildlife = preload("res://主畫面飛鳥與蝴蝶.gd")
const DESIGN_SIZE := Vector2(1280, 720)
const MENU_ORIGIN := Vector2(110, 258)
const TITLE_SIZE := Vector2(350, 86)
const TITLE_INK_BOUNDS := Rect2(97, 88, 2008, 561)
const TITLE_MENU_GAP := 22.0
const START_HEIGHT := 56.0

var elapsed := 0.0
var _wind := ShaderMaterial.new()
var _meadow := ShaderMaterial.new()
var _landscape: Control
var _menu: Control
var _wildlife_canvas: Control
var _air: Control
var _start_button: Button
var _start_flash: Panel
var _motion_toggle: Button
var _fullscreen_toggle: Button
var _art_credits: Button
var _animation_enabled := true
var _settle := 0.0
var _wildlife := Wildlife.new()


func _ready() -> void:
	_wind.shader = Wind
	_wind.set_shader_parameter("sky_art", Land)
	_landscape = Control.new()
	_landscape.size = DESIGN_SIZE
	_landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_landscape)
	var landscape := _make_picture(_landscape, Land, Vector2.ZERO, DESIGN_SIZE)
	landscape.material = _wind
	_meadow.shader = preload("res://主畫面草穗.gdshader")
	var stems := MeshInstance2D.new()
	stems.mesh = preload("res://主畫面草穗.gd").build()
	stems.material = _meadow
	_landscape.add_child(stems)
	_wildlife_canvas = Control.new()
	_wildlife_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_landscape.add_child(_wildlife_canvas)
	_wildlife_canvas.draw.connect(func(): _wildlife.draw(_wildlife_canvas, elapsed))
	_menu = Control.new()
	_menu.size = DESIGN_SIZE
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	# Use the visible strokes as the alignment edge, including when the image has transparent margins.
	var image_scale := TITLE_SIZE / TITLE_INK_BOUNDS.size
	var wordmark := _make_picture(_menu, Wordmark, MENU_ORIGIN - TITLE_INK_BOUNDS.position * image_scale,
		Wordmark.get_size() * image_scale)
	wordmark.name = "GameWordmark"
	var ink := ShaderMaterial.new()
	ink.shader = Ink
	wordmark.material = ink

	_air = Control.new()
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_air)
	_air.draw.connect(_draw_title_effect)

	_start_button = Button.new()
	_start_button.name = "Start"
	_start_button.text = Copy.Menu.PLAY
	_start_button.theme_type_variation = &"TitleStart"
	_start_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_start_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_button.position = MENU_ORIGIN + Vector2(0, TITLE_SIZE.y + TITLE_MENU_GAP)
	_start_button.size = Vector2(TITLE_SIZE.x, START_HEIGHT)
	_start_button.pivot_offset = _start_button.size * 0.5
	_menu.add_child(_start_button)
	_start_button.pressed.connect(_confirm_start)
	_start_flash = Panel.new()
	_start_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_flash.modulate.a = 0.0
	var flash_style := StyleBoxFlat.new()
	flash_style.bg_color = Color(0.92, 0.67, 0.36, 0.35)
	flash_style.border_color = Color(1.0, 0.86, 0.62)
	flash_style.border_width_top = 1
	flash_style.border_width_bottom = 2
	_start_flash.add_theme_stylebox_override("panel", flash_style)
	_start_button.add_child(_start_flash)
	_start_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arrow := Node2D.new()
	arrow.position = Vector2(TITLE_SIZE.x - 25.0, START_HEIGHT * .5)
	_start_button.add_child(arrow)
	arrow.draw.connect(func():
		arrow.draw_polyline(PackedVector2Array([Vector2(-4, -6), Vector2(2, 0), Vector2(-4, 6)]),
			Color("#ddc99e"), 1.6, true)
	)

	_motion_toggle = _footer_button("MotionToggle", -133.0, -22.0)
	_motion_toggle.text = Copy.Menu.PAUSE
	_motion_toggle.pressed.connect(func():
		_animation_enabled = not _animation_enabled
		_motion_toggle.text = Copy.Menu.PAUSE if _animation_enabled else Copy.Menu.RESUME
	)
	_fullscreen_toggle = _footer_button("FullscreenToggle", -296.0, -143.0)
	set_fullscreen_label(get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN])
	_fullscreen_toggle.pressed.connect(func(): fullscreen_requested.emit())
	_art_credits = _footer_button("ArtCredits", -411.0, -306.0)
	_art_credits.text = Copy.Menu.ART_CREDITS
	_art_credits.pressed.connect(_show_art_credits)
	_start_button.grab_focus()
	resized.connect(_layout_layers)
	_layout_layers()


func _show_art_credits() -> void:
	var credits := AcceptDialog.new()
	credits.title = Copy.Menu.ART_CREDITS
	credits.ok_button_text = Copy.Menu.BACK_TO_MENU
	credits.exclusive = true
	var body := RichTextLabel.new()
	body.text = FileAccess.get_file_as_string("res://素材/序章/房間紙紋授權.txt")
	body.selection_enabled = true
	body.add_theme_font_size_override("normal_font_size", 16)
	credits.add_child(body)
	add_child(credits)
	credits.confirmed.connect(credits.queue_free)
	credits.canceled.connect(credits.queue_free)
	credits.popup_centered_clamped(Vector2i(720, 500), .9)


func _footer_button(id: String, left: float, right: float) -> Button:
	var button := Button.new()
	button.name = id
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = left
	button.offset_right = right
	button.offset_top = -52.0
	button.offset_bottom = -20.0
	return button


func set_fullscreen_label(enabled: bool) -> void:
	_fullscreen_toggle.text = Controls.hint(Copy.Menu.WINDOWED) if enabled else Controls.hint(Copy.Menu.FULLSCREEN)


func _layout_layers() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var cover := maxf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	_landscape.scale = Vector2.ONE * cover
	_landscape.position = (size - DESIGN_SIZE * cover) * .5
	_menu.position = (size - DESIGN_SIZE) * .5


func _confirm_start() -> void:
	if _start_button.disabled:
		return
	_start_button.disabled = true
	_motion_toggle.disabled = true
	_fullscreen_toggle.disabled = true
	_art_credits.disabled = true
	var settle := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	settle.tween_method(_set_settle, 0.0, 1.0, 0.64)
	settle.tween_property(_motion_toggle, "modulate:a", 0.0, 0.36)
	settle.tween_property(_fullscreen_toggle, "modulate:a", 0.0, 0.36)
	var rest_y := _start_button.position.y
	var feedback := create_tween()
	feedback.tween_property(_start_button, "scale", Vector2(0.975, 0.93), 0.07)
	feedback.parallel().tween_property(_start_button, "position:y", rest_y + 3.0, 0.07)
	feedback.parallel().tween_property(_start_flash, "modulate:a", 1.0, 0.05)
	feedback.tween_property(_start_flash, "modulate:a", 0.10, 0.15)
	feedback.parallel().tween_property(_start_button, "scale", Vector2(1.01, 1.025), 0.15) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	feedback.parallel().tween_property(_start_button, "position:y", rest_y, 0.15)
	feedback.tween_property(_start_flash, "modulate:a", 0.75, 0.065)
	feedback.parallel().tween_property(_start_button, "scale", Vector2.ONE, 0.065)
	feedback.tween_property(_start_flash, "modulate:a", 0.24, 0.16)
	feedback.tween_property(_start_flash, "modulate:a", 0.12, 0.25) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	feedback.tween_callback(func(): started.emit())


func _set_settle(amount: float) -> void:
	_settle = amount
	_wind.set_shader_parameter("settle", amount)
	_air.modulate.a = lerpf(1.0, 0.45, amount)
	_wildlife_canvas.modulate.a = _air.modulate.a
	_air.queue_redraw()


func _make_picture(parent: Control, texture: Texture2D, at: Vector2, dimensions: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = at
	picture.size = dimensions
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture


func _process(delta: float) -> void:
	if not _animation_enabled:
		return
	elapsed += delta * lerpf(1.0, 0.12, _settle)
	_wind.set_shader_parameter("elapsed", elapsed)
	_meadow.set_shader_parameter("elapsed", elapsed)
	_wildlife.advance(elapsed)
	_wildlife_canvas.queue_redraw()
	_air.queue_redraw()


func _draw_title_effect() -> void:
	var stage := fmod(elapsed + 4.3, 15.0)
	var age := fmod(stage, 5.0)
	if age > 0.72:
		return
	var progress := age / 0.72
	var alpha := smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.48, 1.0, progress)) * (1.0 - _settle)
	var gold := Color(1.0, 0.78, 0.47, alpha)
	if stage < 5.0:
		_air.draw_colored_polygon(PackedVector2Array([
			Vector2(532, 142), Vector2(392, 228), Vector2(238, 366),
			Vector2(402, 258)
		]), Color(0.99, 0.56, 0.26, .43 * alpha))
		_air.draw_colored_polygon(PackedVector2Array([
			Vector2(532, 142), Vector2(391, 236), Vector2(238, 366),
			Vector2(404, 244)
		]), gold)
	elif stage < 10.0:
		var tip := Vector2(102 + 465 * progress, 315 - 42 * progress)
		_air.draw_line(tip - Vector2(137, -13), tip, gold, 2.6, true)
		_air.draw_colored_polygon(PackedVector2Array([
			tip, tip - Vector2(22, 4), tip - Vector2(15, -1), tip - Vector2(22, -6)
		]), gold)
	else:
		for index in range(13):
			var ray := Vector2.from_angle(index * 2.4)
			var point := Vector2(296, 297) + ray * Vector2(174, 48) * (0.56 + progress)
			_air.draw_circle(point, 1.2 + (index % 3), Color(0.72, 0.66, 1.0, alpha), true, -1, true)
