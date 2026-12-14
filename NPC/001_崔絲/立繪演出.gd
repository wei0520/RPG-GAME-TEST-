extends Node2D

# 每對眼皮依圖集內單張立繪的原尺寸定位，座標不含圖集的邊距。
# 最後一欄是呼吸週期。緊張時呼吸較短，平靜後逐漸放慢。
const POSES := {
	"驚慌": [Rect2(332, 207, 66, 56), Rect2(438, 218, 46, 53), 2.25],
	"開心": [Rect2(338, 225, 66, 45), Rect2(442, 231, 44, 42), 2.90],
	"生氣": [Rect2(334, 250, 69, 39), Rect2(434, 249, 42, 40), 2.65],
	"安撫": [Rect2(334, 217, 65, 48), Rect2(439, 226, 46, 45), 3.75],
	"擔憂": [Rect2(336, 249, 63, 33), Rect2(438, 252, 42, 31), 3.45],
	"平常": [Rect2(334, 217, 65, 49), Rect2(439, 227, 46, 46), 3.70],
}
const LASH := Color("#371c1f")
const LID := Color("#e5a786")
const CREASE := Color("#ad6e59")
const HAIR := Color("#853836")
const OUTLINE := Color("#431e22")

var _ink := ShaderMaterial.new()
var _image: TextureRect
var _pose: Array
var _rng := RandomNumberGenerator.new()
var _next_blink := 0.0
var _blink := 0.0
var _double := false
var _phase := 0.0
var _period := 3.2
var _air := 0.0
var _elapsed := 0.0


func _ready() -> void:
	_image = get_parent() as TextureRect
	_ink.shader = preload("res://NPC/001_崔絲/立繪筆觸.gdshader")
	_image.material = _ink
	_image.offset_left = -1.3
	_image.offset_right = 1.3
	_image.offset_bottom = 3.0
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_image.resized.connect(_fit)
	visibility_changed.connect(_sync_process)
	_next_blink = _rng.randf_range(1.25, 2.6)
	_air = _rng.randf_range(0, TAU)
	_sync_process()


func _sync_process() -> void:
	set_process(is_visible_in_tree() and not _pose.is_empty())


func cue(expression: String) -> void:
	var sheet := _image.texture as AtlasTexture
	_ink.set_shader_parameter("origin_px", sheet.region.position if sheet else Vector2.ZERO)
	_ink.set_shader_parameter("reaching", expression == "驚慌")
	_pose = POSES.get(expression, [])
	# 只重設眼皮，呼吸和風的節奏持續。
	_blink = 0.0
	_next_blink = maxf(_next_blink, .42)
	_fit()
	_sync_process()
	queue_redraw()


func _fit() -> void:
	if _image.texture == null or _image.size.y <= 0.0:
		return
	scale = _image.size / _image.texture.get_size()


func _process(delta: float) -> void:
	# 只在立繪可見時更新。眨眼以秒計時，偶爾接一次短的二連眨。
	_elapsed += delta
	if _elapsed < 1.0 / 30.0:
		return
	var dt := _elapsed
	_elapsed = 0.0
	_update_blink(dt)
	_period = lerpf(_period, _pose[2], minf(1.0, dt * 2.2))
	_phase = fposmod(_phase + dt * TAU / _period, TAU)
	_air += dt
	# 吸氣快、吐氣慢。整個上身沿垂直方向移動，框底預留 3 像素衣襬。
	var lift := .5 - .5 * cos(_phase + .31 * (1.0 - cos(_phase)))
	_image.position.y = -lift * 2.0 * (_image.size.y / 199.0)
	queue_redraw()


func _update_blink(dt: float) -> void:
	_next_blink -= dt
	if _next_blink <= -.20:
		if not _double and _rng.randf() < .14:
			_double = true
			_next_blink = _rng.randf_range(.12, .22)
		else:
			_double = false
			_next_blink = _rng.randf_range(2.1, 5.4)
	var age := -_next_blink
	_blink = smoothstep(0.0, .06, age) * (1.0 - smoothstep(.098, .20, age))


func _draw() -> void:
	if _pose.is_empty():
		return
	if _blink > .01:
		_eyelid(_pose[0], false)
		_eyelid(_pose[1], true)
	# 髮根釘在髮束上，各撮髮梢有不同的振幅與延遲。
	var breeze := sin(_air * 1.84) * 6.0 + sin(_air * 3.15) * 2.5 + sin(_phase - .62) * 2.5
	var lag := sin(_air * 1.84 - .83) * 5.7 + sin(_air * 2.97) * 2.8
	_lock(Vector2(163, 326), Vector2(112, 349), Vector2(79 + breeze, 321 + lag), Vector2(86 + breeze, 288 + lag), 9.0)
	_lock(Vector2(138, 349), Vector2(95, 354), Vector2(70 + lag, 389 + breeze), Vector2(95 + lag, 413 + breeze), 6.0)
	_lock(Vector2(521, 185), Vector2(569, 208), Vector2(556 + lag, 253), Vector2(531 + breeze, 266 + lag), 5.2)
	_lock(Vector2(287, 54), Vector2(232, 47), Vector2(203 + breeze * .6, 87), Vector2(205 + lag, 118 + breeze), 4.5)


func _lock(root: Vector2, a: Vector2, b: Vector2, tip: Vector2, width: float) -> void:
	var ribbon := PackedVector2Array()
	ribbon.resize(22)
	for i in 11:
		var t := i / 10.0
		var point := root.bezier_interpolate(a, b, tip, t)
		var normal := root.bezier_derivative(a, b, tip, t).orthogonal().normalized()
		var radius := .4 + width * .5 * (1.0 - t * t)
		ribbon[i] = point + normal * radius
		ribbon[21 - i] = point - normal * radius
	draw_colored_polygon(ribbon, HAIR)
	draw_polyline(ribbon, OUTLINE, 1.5, true)


func _eyelid(bounds: Rect2, far: bool) -> void:
	# 眼尾朝外，近眼、遠眼分別繪製。上眼皮下落後才讓睫毛收成一條弧線。
	var w := bounds.size.x
	var h := bounds.size.y
	var origin := bounds.position
	if far:
		origin.x += w
		w = -w
	draw_set_transform(origin, 0, Vector2(signf(w), 1))
	w = absf(w)
	var top := PackedVector2Array([Vector2(0, h * .23), Vector2(w * .27, h * .07),
		Vector2(w * .63, 0), Vector2(w * .94, h * .08), Vector2(w, h * .32)])
	var edge := PackedVector2Array()
	var lid := top.duplicate()
	for i in 11:
		var t := i * .1
		var curve := 4.0 * t * (1.0 - t)
		var y := lerpf(.33 - curve * .25, .68 + curve * .34, _blink)
		var p := Vector2(t * w, h * y)
		lid.append(Vector2(w - p.x, p.y))
		# 睫毛緊貼眼皮，閉合時眼角往內收，眼尾稍微抬起。
		var close := smoothstep(.66, 1.0, _blink)
		edge.append(Vector2(lerpf(p.x, w * (.065 + t * .81), close),
			p.y - close * h * (.064 + .17 * curve)))
	draw_colored_polygon(lid, LID)
	draw_polyline(top.slice(1, 4), CREASE, 1.9, true)
	edge[0] += Vector2(-2, -h * .12)
	draw_polyline(edge, LASH, 3.1, true)
	draw_polyline(edge.slice(0, 8), LASH, 4.7, true)
	draw_line(edge[1], edge[1] - Vector2(6, 6), LASH, 2.6, true)
	draw_set_transform(Vector2.ZERO)
