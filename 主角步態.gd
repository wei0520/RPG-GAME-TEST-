extends RefCounted

# 每前進一個步距才換腳。腳步聲和腳底接觸地面共用這個節點。
# 左右腳各五步、各 225 像素，避免長期偏向某一腳。
const STRIDES := [45.0, 47.0, 46.0, 44.0, 42.0, 43.0, 45.0, 48.0, 47.0, 43.0]
const SETTLE_SECONDS := .20
const START_DISTANCE := 96.0
const TURN_DELAY := .023
const CONTACT_SECONDS := .043
const Appearance = preload("res://主角造型.gd")

var facing := Vector2.RIGHT
var phase := PI * .5
var weight := 0.0
var _stride := 0
var _stop_time := 0.0
var _stop_weight := 0.0
var _turn_dip := 0.0
var _turn_wait := 0.0
var _start_distance := 0.0
var _start_weight := 0.0
var motion := Vector2.RIGHT
var compression := 0.0
var lean := 0.0
var _contact_time := CONTACT_SECONDS


func rest(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		facing = direction.normalized()
	motion = facing
	compression = 0.0
	lean = 0.0
	_contact_time = CONTACT_SECONDS
	_start_distance = 0.0
	_start_weight = 0.0
	_turn_wait = 0.0
	phase = PI * .5
	weight = 0.0
	_stop_time = 0.0
	_turn_dip = 0.0


static func foot_lift(angle: float) -> float:
	# 每隻腳在單步約 39% 處到頂，換腳點仍在 π 的整數倍。
	return sin(angle + .36 * absf(sin(angle)))


# 從腳接地的精確時刻算緩衝，與畫面更新頻率無關。
func _impact(elapsed: float) -> void:
	_contact_time = minf(CONTACT_SECONDS, elapsed)
	var t := _contact_time / CONTACT_SECONDS
	compression = cos(t * PI) * (1.0 - smoothstep(.14, 1.0, t)) * weight


func body_shift() -> Vector2:
	var rise := absf(foot_lift(phase))
	var offset := Vector2(0, (.07 - .78 * rise * rise) * weight + .22 * compression)
	return offset + facing * Vector2(.88, .38) * lean


func advance(displacement: Vector2, delta: float) -> bool:
	if displacement.is_zero_approx():
		if weight <= 0.0:
			return false
		if _stop_time == 0.0:
			_stop_weight = weight
		_stop_time += delta
		var t := minf(1.0, _stop_time / SETTLE_SECONDS)
		weight = _stop_weight * (1.0 - smoothstep(0.0, 1.0, t))
		lean = _stop_weight * sin(PI * t) * (1.0 - .42 * t)
		_impact(_contact_time + delta)
		if _stop_time >= SETTLE_SECONDS:
			rest(facing)
		return false
	if _stop_time > 0.0:
		_start_distance = 0.0
		_start_weight = weight
		_stop_time = 0.0
	lean = move_toward(lean, 0.0, delta * 9.0)
	# 腳先順著實際位移走，肩線與頭部在大轉向時稍晚跟上。
	var next := displacement.normalized()
	if weight > .1 and motion.dot(next) < .7:
		_turn_wait = TURN_DELAY
	motion = next
	var angle := facing.angle_to(motion)
	var turn_limit := maxf(0.0, delta - _turn_wait) * 24
	_turn_wait = maxf(0.0, _turn_wait - delta)
	var turn := clampf(angle, -turn_limit, turn_limit)
	var dip := .34 * smoothstep(PI * .25, PI * .8, absf(angle)) * weight
	_turn_dip = maxf(dip, _turn_dip - delta * 2.1)
	# 水平折返直接換到另一側，避免中間閃出不相關的正面或背面。
	if _turn_wait == 0.0 and facing.dot(motion) < -.98 and Appearance.is_profile(motion):
		facing = motion
	else:
		facing = facing.rotated(turn).normalized()
	_start_distance = minf(START_DISTANCE, _start_distance + displacement.length())
	var start := _start_distance / START_DISTANCE
	var drive := lerpf(_start_weight, 1.0, .32 * start + .68 * smoothstep(0, 1, start))
	weight = move_toward(weight, minf(drive, 1.0 - _turn_dip), delta * 8.0)
	# 只在落腳時切換步距。跨過接觸點的餘量用下一步的長度換算。
	var distance := displacement.length()
	var since_contact := _contact_time + delta
	var landed := false
	while distance > 0.0:
		var boundary := PI if phase < PI else TAU
		var remaining: float = (boundary - phase) / PI * STRIDES[_stride]
		if distance < remaining:
			phase += PI * distance / STRIDES[_stride]
			break
		distance -= remaining
		since_contact = delta * distance / displacement.length()
		_stride = (_stride + 1) % STRIDES.size()
		phase = PI if boundary == PI else 0.0
		landed = true
	_impact(since_contact)
	return landed


func draw(canvas: CanvasItem, at: Vector2, ink: Color, light := Vector3.ZERO, eating := -1.0) -> void:
	# 鏡射時保留左右腳的先後順序，原地轉身不重置步伐。
	var mirror := -1.0 if facing.x < -.001 and (facing.y >= -.32 or Appearance.is_profile(facing)) else 1.0
	var direction := Vector2(facing.x * mirror, facing.y)
	if mirror < 0:
		light = Vector3(light.y, light.x, light.z)
	canvas.draw_set_transform(at, 0.0, Vector2(mirror, 1))
	var flip := Vector2(mirror, 1)
	var arm := cos(phase - .24) * weight * mirror * .80
	Appearance.draw(canvas, direction, ink, cos(phase) * weight * mirror, foot_lift(phase) * weight * mirror,
		light, eating, motion * flip, body_shift() * flip, arm, compression)
	canvas.draw_set_transform(Vector2.ZERO)
