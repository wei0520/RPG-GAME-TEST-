extends "res://NPC/場景人物.gd"

const Gait = preload("res://主角步態.gd")
const Figure = preload("res://NPC/村民/像素人偶.gd")
const Paths = preload("res://共用/步行路網.gd")
const PERIOD := "序章清晨"

var gait := Gait.new()
var figure := Figure.new()
var activity: String
var route: PackedVector2Array
var pauses: PackedFloat32Array
var pace: float
var _speed := 0.0
var index := 0
var direction := 1
var facing := 1
var waiting := 0.0
var duration := 0.0
var filled := false
var elapsed := 0.0
var blink := 0.0
var _next_blink := 0.0
var _offset := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var visit: Dictionary = profile.routine[PERIOD]
	activity = visit["活動"]
	route = visit["動線"]
	pauses = visit["停留秒數"]
	pace = visit["步速"]
	_rng.seed = profile.id.hash()
	elapsed = _rng.randf_range(0.,5.)
	_next_blink = _rng.randf_range(.7,4.3)
	name = activity
	figure.prepare(self,activity)
	_arrive()
	# 清晨的第一趟錯開出發，讓井邊和橋頭各有自己的節奏。
	if activity == "過橋":
		waiting = 2.6
		duration = waiting


func _arrive() -> void:
	if index == 0 or index == route.size()-1:
		direction = 1 if index == 0 else -1
	duration = pauses[index] * _rng.randf_range(.87,1.16)
	waiting = duration
	facing = direction
	if waiting > 0.:
		_speed = 0.
		if index == 0 or index == route.size()-1:
			facing = -direction


func work_progress() -> float:
	return 1.0 - waiting/duration if waiting > 0.0 else 0.0


# position 包含讓道的側移，動線始終沿原本的田埂或橋面。
func advance(dt: float, player: Vector2, grid: Paths, unit: float, view: Rect2) -> void:
	elapsed += dt
	_next_blink -= dt
	if _next_blink <= 0.0:
		blink = .135
		_next_blink = _rng.randf_range(2.4,5.8)
	blink = maxf(0.,blink-dt)
	var base := position - _offset
	var relative := player - (origin + base)
	var side := Vector2.ZERO
	var space := 40. if waiting > 0. else 71.
	if absf(relative.x) < space and absf(relative.y) < 34:
		var side_sign := signf(_offset.y) if absf(_offset.y) > 1. else (-1. if relative.y >= 0. else 1.)
		for dy: float in [side_sign*29.,-side_sign*29.,side_sign*17.,-side_sign*17.]:
			var next := origin + base + Vector2(0,dy)
			if absf(relative.y-dy) >= 21. and grid.clear_path(at*unit,next*unit):
				side.y = dy
				break
	var before := position
	var shift := _offset.move_toward(side,dt*110.)
	var step := base
	if waiting > 0.:
		# 讓位時先收起工具，回到工作點才接續。
		if shift.is_zero_approx():
			waiting = maxf(0.,waiting-dt)
			if activity == "取水" and waiting <= duration*.45:
				filled = index == 0
			if waiting <= 0.:
				facing = direction
	else:
		var target := route[index+direction]
		var speed := pace * (.83 if filled else 1.)
		if pauses[index+direction] > 0.:
			speed *= lerpf(.32,1.,smoothstep(0.,24.,base.distance_to(target)))
		_speed = move_toward(_speed,speed,pace*dt*4.5)
		step = base.move_toward(target,_speed*dt)
	# 讓出一側後沿路繼續前進，主角停在橋頭時也能錯身。
	if grid.clear_path(at*unit,(origin+step+shift)*unit):
		_offset = shift
		position = step+shift
		if step == route[index+direction]:
			index += direction
			_arrive()
	elif grid.clear_path(at*unit,(origin+base)*unit):
		_offset = _offset.move_toward(Vector2.ZERO,dt*110.)
		position = base+_offset
	gait.advance((position-before)*unit,dt)
	visible = view.has_point(at)
	if visible:
		modulate.a = lerpf(.48,1.,smoothstep(5.,29.,at.distance_to(player)))
		queue_redraw()


func paint(_anchor: Vector2, _progress: float, _light: float) -> void:
	var work := work_progress() if _offset.is_zero_approx() else 0.
	figure.render(facing,gait,elapsed,blink>0.,work,filled,index)
