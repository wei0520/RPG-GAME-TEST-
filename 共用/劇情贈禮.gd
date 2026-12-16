extends Control

signal accepted

const Icons = preload("res://共用/物品圖示.gd")
const Controls = preload("res://共用/操作輸入.gd")
const Copy = preload("res://文字/選單與序章文字.gd")
const Coin = preload("res://素材/序章/銀幣輕響.wav")
const Cloth = preload("res://素材/序章/布包輕放.wav")
const GOLD := Color("#e4bf87")
const PAPER := Color("#fff1d7")
const START := .38
const STAGGER := .36
const REVEAL := .42
const EXIT := .32

var _title := ""
var _items: Array[StringName] = []
var _amounts: Array[int] = []
var _elapsed := 0.0
var _leaving := false
var _shown := 0
var _hint := ""
var _shade := GradientTexture2D.new()
var _coin := AudioStreamPlayer.new()
var _cloth := AudioStreamPlayer.new()


func _ready() -> void:
	hide()
	set_process(false)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_coin)
	add_child(_cloth)
	_coin.stream = Coin
	_cloth.stream = Cloth
	_shade.gradient = Gradient.new()
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(.5, .5)
	_shade.fill_to = Vector2(1, .5)
	_shade.gradient.offsets = PackedFloat32Array([0, .45, .72, 1])
	_shade.gradient.colors = PackedColorArray([Color("#1d1713f7"), Color("#100e0cef"),
		Color("#09080896"), Color("#09080800")])
	_shade.width = 512
	_shade.height = 256


func present(title: String, items: Dictionary) -> void:
	_title = title
	_items.clear()
	_amounts.clear()
	for id in items:
		_items.append(StringName(id))
		_amounts.append(int(items[id]))
	_hint = Controls.hint(Copy.Dialogue.ACCEPT_GIFT)
	_elapsed = 0
	_shown = 0
	_leaving = false
	modulate.a = 1
	show()
	set_process(true)
	queue_redraw()


func ready_at() -> float:
	return START + STAGGER * (_items.size() - 1) + REVEAL


func confirm() -> void:
	if visible and not _leaving and _elapsed >= ready_at():
		_leaving = true
		_elapsed = 0
		set_process(true)


func _process(delta: float) -> void:
	_elapsed += delta
	if _leaving:
		modulate.a = 1.0 - smoothstep(0, EXIT, _elapsed)
		if _elapsed >= EXIT:
			set_process(false)
			hide()
			accepted.emit()
		return
	while _shown < _items.size() and _elapsed >= START + STAGGER * _shown:
		if _items[_shown] == Icons.SILVER:
			_coin.play()
		else:
			_cloth.play()
		_shown += 1
	if _elapsed >= ready_at() + .3:
		set_process(false)
	queue_redraw()


func _text(font: Font, text: String, at: Vector2, points: int, ink: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, (at - Vector2(width * .5, 0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


func _diamond(at: Vector2, radius: float, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius]), ink)


func _rule(y: float, gap: float, ink: Color) -> void:
	for direction in [-1, 1]:
		var start := Vector2(direction * gap, y)
		_diamond(start, 3, ink)
		draw_line(start + Vector2(6 * direction, 0), Vector2(direction * 199, y), ink * Color(1,1,1,.55))
		_diamond(Vector2(direction * 204, y), 1.5, ink)


func _draw() -> void:
	var t := ready_at() + .3 if _leaving else _elapsed
	var fade := smoothstep(.02, .4, t)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .48 * fade))
	var factor := minf(1, minf(size.x / 560.0, size.y / 440.0))
	var center := Vector2(size.x * .5, minf(size.y * .68, size.y - 150 * factor)).round()
	draw_set_transform(center, 0, Vector2.ONE * factor)
	var ink := Color(1, 1, 1, fade)
	draw_texture_rect(_shade, Rect2(-430, -184, 860, 368), false, ink)
	var font := get_theme_font("font", "JourneyHeading")
	_rule(-87, 93, ink * GOLD)
	_text(font, _title, Vector2(0, -78), 26, PAPER * ink)
	var spacing := minf(168.0, 420.0 / _items.size())
	for i in _items.size():
		var id := _items[i]
		var progress := clampf((t - START - STAGGER * i) / REVEAL, 0, 1)
		var show_item := Color(1, 1, 1, smoothstep(0, .8, progress))
		var x := roundf((i - (_items.size() - 1) * .5) * spacing)
		var at := Vector2(x, -14 + roundf(18 * pow(1.0 - progress, 3)))
		draw_circle(at, 43, Color("#211e1a") * show_item)
		draw_arc(at, 43, 0, TAU, 96, Color("#756043") * show_item, 1, true)
		for side in [-1, 1]:
			var theta: float = side * PI * .5
			draw_arc(at, 47, theta - .54, theta + .54, 32, GOLD * show_item, 1, true)
			_diamond(at + Vector2(47 * side, 0), 2.5, show_item * GOLD)
		var icon := Icons.icon(id)
		if icon:
			draw_texture_rect(icon, Rect2(at - Vector2(32, 32), Vector2(64, 64)), false, show_item)
		_text(font, "%s  × %d" % [Icons.TITLES.get(id, id), _amounts[i]], at + Vector2(0, 77), 21, show_item * PAPER)
	_rule(86, 8, ink * GOLD)
	_diamond(Vector2(0,86), 4, ink * PAPER)
	var hint_alpha := smoothstep(ready_at() - .05, ready_at() + .22, t)
	_text(get_theme_default_font(), _hint, Vector2(0, 119), 15, Color(.92, .86, .76, hint_alpha))
