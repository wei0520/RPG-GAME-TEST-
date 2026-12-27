extends "res://NPC/場景人物.gd"

const SHEET := preload("res://NPC/004_神祕斗篷人/場景動作.png")
const BODY := Rect2(-13, -26, 26, 45)
const DIRECTIONS := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]
var facing := Vector2.DOWN
var _stride := 0.0
var _remaining := 0.0
var _idle := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func face(direction: Vector2) -> void:
	if direction.is_zero_approx(): return
	facing = Vector2(signf(direction.x), 0) if absf(direction.x) > absf(direction.y) else Vector2(0, signf(direction.y))
	queue_redraw()

func _process(delta: float) -> void:
	var previous := frame()
	if _remaining > 0.0:
		var distance := minf(_remaining, 52.0 * delta)
		position = position.move_toward(stop, distance)
		_remaining = position.distance_to(stop)
		_stride = fmod(_stride + distance, 32.0)
		if _remaining == 0.0:
			_idle = 0.0
	else:
		_idle = fmod(_idle + delta, 4.6)
	if previous != frame(): queue_redraw()

func walk_to(destination: Vector2) -> void:
	stop = destination
	face(stop - position)
	_remaining = position.distance_to(stop)
	_stride = 0.0
	queue_redraw()

func frame() -> Vector2i:
	var col := 4 + floori(_stride / 4.0) if _remaining > 0.0 else (2 if _idle >= 3.0 else 0)
	return Vector2i(col, DIRECTIONS.find(facing))

func paint(anchor: Vector2, _progress: float, light: float) -> void:
	draw_set_transform(anchor + Vector2(0,16), 0, Vector2(1,.29))
	draw_circle(Vector2.ZERO, 11, Color(0,0,0,.61))
	draw_set_transform(anchor)
	draw_texture_rect_region(SHEET, BODY, Rect2(Vector2(frame()) * Vector2(32,60), Vector2(32,60)), Color("e9e4e3").lerp(Color.WHITE,light))
