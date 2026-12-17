extends RefCounted

# 每前進一個步距才換腳。腳步聲和腳底接觸地面共用這個節點。
# 左右腳各五步、各 225 像素，避免長期偏向某一腳。
const STRIDES := [45.0, 47.0, 46.0, 44.0, 42.0, 43.0, 45.0, 48.0, 47.0, 43.0]
const SETTLE_SECONDS := .20
const Appearance = preload("res://主角造型.gd")

var facing := Vector2.RIGHT
var phase := PI * .5
var weight := 0.0
var _stride := 0
var _stop_time := 0.0
var _stop_weight := 0.0
var _turn_dip := 0.0


func rest(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		facing = direction.normalized()
	phase = PI * .5
	weight = 0.0
	_stop_time = 0.0
	_turn_dip = 0.0


static func foot_lift(angle: float) -> float:
	# 每隻腳在單步約 39% 處到頂，換腳點仍在 π 的整數倍。
	return sin(angle + .36 * absf(sin(angle)))


func advance(displacement: Vector2, delta: float) -> bool:
	if displacement.is_zero_approx():
		if weight <= 0.0:
			return false
		if _stop_time == 0.0:
			_stop_weight = weight
		_stop_time += delta
		weight = _stop_weight * (1.0 - smoothstep(0.0, SETTLE_SECONDS, _stop_time))
		if _stop_time >= SETTLE_SECONDS:
			rest(facing)
		return false
	_stop_time = 0.0
	# 轉向只改變姿勢，實際走位仍立即聽從鍵盤或路線。
	var angle := facing.angle_to(displacement)
	var turn := clampf(angle, -delta * 24, delta * 24)
	var dip := .34 * smoothstep(PI * .25, PI * .8, absf(angle)) * weight
	_turn_dip = maxf(dip, _turn_dip - delta * 2.1)
	facing = facing.rotated(turn).normalized()
	weight = move_toward(weight, 1.0 - _turn_dip, delta * 8.0)
	# 只在落腳時切換步距。跨過接觸點的餘量用下一步的長度換算。
	var distance := displacement.length()
	var landed := false
	while distance > 0.0:
		var boundary := PI if phase < PI else TAU
		var remaining: float = (boundary - phase) / PI * STRIDES[_stride]
		if distance < remaining:
			phase += PI * distance / STRIDES[_stride]
			break
		distance -= remaining
		_stride = (_stride + 1) % STRIDES.size()
		phase = PI if boundary == PI else 0.0
		landed = true
	return landed


func draw(canvas: CanvasItem, at: Vector2, ink: Color, light := Vector3.ZERO, eating := -1.0) -> void:
	# 鏡射時保留左右腳的先後順序，原地轉身不重置步伐。
	var mirror := -1.0 if facing.x < -.001 and facing.y >= -.32 else 1.0
	var direction := Vector2(facing.x * mirror, facing.y)
	if mirror < 0:
		light = Vector3(light.y, light.x, light.z)
	canvas.draw_set_transform(at, 0.0, Vector2(mirror, 1))
	Appearance.draw(canvas, direction, ink, cos(phase) * weight * mirror, foot_lift(phase) * weight * mirror, light, eating)
	canvas.draw_set_transform(Vector2.ZERO)
