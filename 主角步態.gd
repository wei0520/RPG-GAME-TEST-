extends RefCounted

# 每前進一個步距才換腳。腳步聲和腳底接觸地面共用這個節點。
const STEP_LENGTH := 45.0
const Appearance = preload("res://主角造型.gd")

var facing := Vector2.RIGHT
var phase := PI * .5
var weight := 0.0


func rest(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		facing = direction.normalized()
	phase = PI * .5
	weight = 0.0


func advance(displacement: Vector2, delta: float) -> bool:
	if displacement.is_zero_approx():
		weight = move_toward(weight, 0.0, delta * 8.5)
		if weight == 0:
			phase = PI * .5
		return false
	# 轉向只改變姿勢，實際走位仍立即聽從鍵盤或路線。
	var turn := clampf(facing.angle_to(displacement), -delta * 24, delta * 24)
	facing = facing.rotated(turn).normalized()
	weight = move_toward(weight, 1.0, delta * 11.0)
	var next := phase + PI * displacement.length() / STEP_LENGTH
	var landed := floori(phase / PI) != floori(next / PI)
	phase = fposmod(next, TAU)
	return landed


func draw(canvas: CanvasItem, at: Vector2, ink: Color, light := Vector3.ZERO) -> void:
	# 鏡射時保留左右腳的先後順序，原地轉身不重置步伐。
	var mirror := -1.0 if facing.x < -.001 and facing.y >= -.32 else 1.0
	var direction := Vector2(facing.x * mirror, facing.y)
	if mirror < 0:
		light = Vector3(light.y, light.x, light.z)
	canvas.draw_set_transform(at, 0.0, Vector2(mirror, 1))
	Appearance.draw(canvas, direction, ink, cos(phase) * weight * mirror, sin(phase) * weight * mirror, light)
	canvas.draw_set_transform(Vector2.ZERO)
