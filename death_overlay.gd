extends Control

signal retry_requested
signal title_requested

const BONE := Color("#cfb7a3")
const EMBER := Color("#c87570")
const INK := Color("#1a1318")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

	var backdrop := TextureRect.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.texture = _vignette()
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	content.offset_left = -360
	content.offset_right = 360
	content.offset_top = -210
	content.offset_bottom = 210

	var mark := Control.new()
	mark.name = "DeathSkull"
	mark.position = Vector2(360, 113)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(mark)
	mark.draw.connect(_paint_skull.bind(mark))

	var title := Label.new()
	title.name = "DeathHeading"
	title.text = "您已死亡"
	title.theme_type_variation = &"JourneyHeading"
	title.add_theme_font_size_override("font_size", 69)
	title.add_theme_color_override("font_color", EMBER)
	title.add_theme_color_override("font_shadow_color", Color("#3e1a20"))
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(0, 192)
	title.size.x = 720
	content.add_child(title)

	var commands := HBoxContainer.new()
	commands.mouse_filter = Control.MOUSE_FILTER_IGNORE
	commands.position = Vector2(173, 327)
	commands.add_theme_constant_override("separation", 16)
	content.add_child(commands)
	var retry := _choice(commands, "DeathRetry", "重新挑戰", true, func(): retry_requested.emit())
	var back := _choice(commands, "DeathBack", "返回主畫面", false, func(): title_requested.emit())
	retry.focus_next = retry.get_path_to(back)
	back.focus_next = back.get_path_to(retry)

	for layer in [backdrop, mark, title, commands]:
		layer.modulate.a = 0.0
	var reveal := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(backdrop, "modulate:a", 1.0, 1.10)
	reveal.tween_property(mark, "modulate:a", 1.0, 0.78).set_delay(0.30)
	reveal.tween_property(title, "modulate:a", 1.0, 0.65).set_delay(0.62)
	reveal.tween_property(commands, "modulate:a", 1.0, 0.33).set_delay(1.23)
	reveal.chain().tween_callback(func():
		retry.disabled = false
		back.disabled = false
	)


func _vignette() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.39, 0.73, 1.0])
	gradient.colors = PackedColorArray([
		Color("#29191cf3"), Color("#151013f6"), Color("#0b0a0cf9"), Color("#07080a"),
	])
	var wash := GradientTexture2D.new()
	wash.gradient = gradient
	wash.width = 768
	wash.height = 432
	wash.fill = GradientTexture2D.FILL_RADIAL
	wash.fill_from = Vector2(.50, .41)
	wash.fill_to = Vector2(1.0, .41)
	return wash


func _paint_skull(mark: Control) -> void:
	mark.draw_arc(Vector2.ZERO, 75, -.89, 2.10, 64, Color("#96696b55"), 1, true)
	mark.draw_arc(Vector2.ZERO, 75, 2.38, 5.02, 64, Color("#96696b55"), 1, true)
	mark.draw_line(Vector2(-108, 63), Vector2(-42, 63), Color("#77515578"), 1, true)
	mark.draw_line(Vector2(42, 63), Vector2(108, 63), Color("#77515578"), 1, true)
	var bone := PackedVector2Array([
		Vector2(-48, -15), Vector2(-45, -33), Vector2(-33, -49), Vector2(-14, -58),
		Vector2(11, -58), Vector2(31, -50), Vector2(44, -36), Vector2(49, -18),
		Vector2(46, 2), Vector2(34, 14), Vector2(29, 29), Vector2(22, 45),
		Vector2(11, 52), Vector2(-11, 52), Vector2(-23, 44), Vector2(-29, 28),
		Vector2(-34, 14), Vector2(-46, 2),
	])
	mark.draw_colored_polygon(bone, Color("#8b6864"))
	mark.draw_colored_polygon(PackedVector2Array([
		Vector2(-43, -16), Vector2(-39, -35), Vector2(-25, -48), Vector2(-9, -53),
		Vector2(12, -53), Vector2(29, -47), Vector2(39, -34), Vector2(42, -17),
		Vector2(32, 4), Vector2(19, 16), Vector2(20, 40), Vector2(11, 47),
		Vector2(-11, 47), Vector2(-21, 39), Vector2(-21, 17), Vector2(-35, 7),
	]), BONE)
	bone.append(bone[0])
	mark.draw_polyline(bone, Color("#e1c7b07d"), 1.25, true)

	for side: float in [-1.0, 1.0]:
		var socket := PackedVector2Array([
			Vector2(side * 9, -11), Vector2(side * 19, -20), Vector2(side * 33, -18),
			Vector2(side * 37, -10), Vector2(side * 33, 1), Vector2(side * 24, 7),
			Vector2(side * 15, 4),
		])
		mark.draw_colored_polygon(socket, INK)
		mark.draw_line(Vector2(side * 28, 14), Vector2(side * 35, 7), Color("#663f43"), 1.5, true)
	mark.draw_colored_polygon(PackedVector2Array([
		Vector2(0, 1), Vector2(7, 17), Vector2(1, 15), Vector2(-6, 18),
	]), INK)
	mark.draw_polyline(PackedVector2Array([Vector2(-17, 29), Vector2(0, 32), Vector2(17, 29)]), INK, 2, true)
	for x in range(-14, 15, 7):
		mark.draw_line(Vector2(x, 25), Vector2(x, 38), Color("#785355"), 1, true)
	mark.draw_polyline(PackedVector2Array([
		Vector2(12, -51), Vector2(8, -40), Vector2(15, -33), Vector2(13, -25),
	]), Color("#785355"), 1.2, true)


func _choice(parent: HBoxContainer, key: String, label: String, prominent: bool, action: Callable) -> Button:
	var button := Button.new()
	button.name = key
	button.text = label
	button.custom_minimum_size = Vector2(179, 48)
	button.theme_type_variation = &"JourneyCommand"
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _frame(Color("#48282d") if prominent else Color("#171317"),
		Color("#a26869") if prominent else Color("#5d484d")))
	button.add_theme_stylebox_override("hover", _frame(Color("#704047"), Color("#cb8a82")))
	button.add_theme_stylebox_override("pressed", _frame(Color("#382126"), EMBER))
	button.add_theme_stylebox_override("disabled", _frame(Color("#2c1e23"), Color("#63474b")))
	button.disabled = true
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _frame(fill: Color, line: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = line
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style
