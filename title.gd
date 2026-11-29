extends Control

signal started

const Land = preload("res://assets/background.jpg")
const Wordmark = preload("res://assets/wordmark-weibei.png")
const StartArt = preload("res://assets/start-button.png")
const Wind = preload("res://title_wind.gdshader")
const Ink = preload("res://title_ink.gdshader")
const Wildlife = preload("res://title_wildlife.gd")
const DESIGN_SIZE := Vector2(1280, 720)

var elapsed := 0.0
var _wind := ShaderMaterial.new()
var _landscape: Control
var _menu: Control
var _wildlife_canvas: Control
var _air: Control
var _start_button: Button
var _start_flash: Panel
var _motion_toggle: Button
var _animation_enabled := true
var _settle := 0.0
var _wildlife := Wildlife.new()


func _ready() -> void:
	_wind.shader = Wind
	_landscape = Control.new()
	_landscape.size = DESIGN_SIZE
	_landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_landscape)
	var landscape := _make_picture(_landscape, Land, Vector2.ZERO, DESIGN_SIZE)
	landscape.material = _wind
	_wildlife_canvas = Control.new()
	_wildlife_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_landscape.add_child(_wildlife_canvas)
	_wildlife_canvas.draw.connect(func(): _wildlife.draw(_wildlife_canvas, elapsed))
	_menu = Control.new()
	_menu.size = DESIGN_SIZE
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	var wordmark := _make_picture(_menu, Wordmark, Vector2(100, 250), Vector2(370, 102))
	var ink := ShaderMaterial.new()
	ink.shader = Ink
	wordmark.material = ink

	_air = Control.new()
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_air)
	_air.draw.connect(_draw_title_effect)

	_start_button = Button.new()
	_start_button.name = "Start"
	_start_button.position = Vector2(100, 373)
	_start_button.size = Vector2(300, 56)
	_start_button.pivot_offset = _start_button.size * 0.5
	_start_button.tooltip_text = "開始試玩"
	for style in ["normal", "pressed", "hover", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.06, 0.12, 0.15, 0.37 if style == "normal" else 0.75)
		box.border_width_bottom = 1
		box.border_color = Color("#b5a785")
		_start_button.add_theme_stylebox_override(style, box)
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
	_make_picture(_start_button, StartArt, Vector2.ZERO, Vector2(247, 56))
	_start_button.grab_focus()

	_motion_toggle = Button.new()
	_motion_toggle.text = "暫停動態"
	_motion_toggle.position = Vector2(1130, 654)
	_motion_toggle.custom_minimum_size.x = 102
	_motion_toggle.pressed.connect(func():
		_animation_enabled = not _animation_enabled
		_motion_toggle.text = "暫停動態" if _animation_enabled else "播放動態"
	)
	_menu.add_child(_motion_toggle)
	resized.connect(_layout_layers)
	_layout_layers()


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
	var settle := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	settle.tween_method(_set_settle, 0.0, 1.0, 0.64)
	settle.tween_property(_motion_toggle, "modulate:a", 0.0, 0.36)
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
