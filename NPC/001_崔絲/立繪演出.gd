extends Node2D

# 每欄一種表情，由上到下依序為睜眼、半閉、閉眼。
const FRAME_SIZE := Vector2(172, 199)
const BREATH_SECONDS := {
	"難過": 4.10, "開心": 2.90, "生氣": 2.65,
	"安撫": 3.75, "擔憂": 3.45, "平常": 3.70,
}

var _ink := ShaderMaterial.new()
var _image: TextureRect
var _frame: Control
var _rest := Vector2.ZERO
var _target_period := 0.0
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
	_frame = _image.get_parent() as Control
	_ink.shader = preload("res://NPC/001_崔絲/立繪筆觸.gdshader")
	_image.material = _ink
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_image.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_frame.resized.connect(_fit)
	visibility_changed.connect(_sync_process)
	_next_blink = _rng.randf_range(1.25, 2.6)
	_air = _rng.randf_range(0, TAU)
	_sync_process()


func _exit_tree() -> void:
	_frame.resized.disconnect(_fit)


func _sync_process() -> void:
	set_process(is_visible_in_tree() and _target_period > 0.0 and _image.texture != null)


func cue(expression: String) -> void:
	var sheet := _image.texture as AtlasTexture
	_ink.set_shader_parameter("origin_px", sheet.region.position)
	_target_period = BREATH_SECONDS.get(expression, BREATH_SECONDS["平常"])
	# 換表情時張眼，呼吸和髮尾沿用原本的節奏。
	_blink = 0.0
	_next_blink = maxf(_next_blink, .42)
	_ink.set_shader_parameter("blink_offset_px", 0.0)
	_fit()
	_sync_process()


func _fit() -> void:
	if _image.texture == null:
		return
	# 標準框以原尺寸顯示，左右各留 6、上留 4、下留 3 像素。
	var ratio := minf(1.0, minf(_frame.size.x / FRAME_SIZE.x, _frame.size.y / FRAME_SIZE.y))
	_image.size = _image.texture.get_size() * ratio
	_rest = ((_frame.size - _image.size) * .5).round()
	_update_lift()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 1.0 / 30.0:
		return
	var dt := _elapsed
	_elapsed = 0.0
	_update_blink(dt)
	_period = lerpf(_period, _target_period, minf(1.0, dt * 2.2))
	_phase = fposmod(_phase + dt * TAU / _period, TAU)
	_air += dt
	_update_lift()
	var breeze := sin(_air * 1.84) + .3 * sin(_air * 3.15) + .26 * sin(_phase - .62)
	_ink.set_shader_parameter("sway", breeze > .55)


func _update_lift() -> void:
	# 吸氣快、吐氣慢。整像素起伏，避免移動時輪廓閃爍。
	var lift := 1.0 - cos(_phase + .31 * (1.0 - cos(_phase)))
	var rise := roundf(lift * _image.size.y / _image.texture.get_height())
	_image.position = _rest - Vector2(0, minf(_rest.y, rise))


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
	var previous_row := roundi(_blink * 2.0)
	_blink = smoothstep(0.0, .06, age) * (1.0 - smoothstep(.098, .20, age))
	var row := roundi(_blink * 2.0)
	if row != previous_row:
		_ink.set_shader_parameter("blink_offset_px", float(row * _image.texture.get_height()))
