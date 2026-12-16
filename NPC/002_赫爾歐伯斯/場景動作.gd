extends "res://NPC/場景人物.gd"

# 每列依序為正面、右、背面、左。前四格是兩段呼吸各自的開眼與閉眼。
const SHEET = preload("res://NPC/002_赫爾歐伯斯/場景動作.png")
const BODY := Rect2(-13, -26.2, 26, 45)
const DIRECTIONS := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]
const STRIDE := 32.0
const SPEED := 52.0
var facing := Vector2.UP
var _breath := 0.0
var _blink := randf_range(1.5, 4.5)
var _closed := false
var _started := false


func _ready() -> void:
	if start != stop:
		set_approach(0.0)
	else:
		facing = Vector2.DOWN


func player_entered() -> void:
	if not _started and approach < 1.0:
		_started = true
		var delta_pos := stop - start
		facing = Vector2(signf(delta_pos.x), 0) if absf(delta_pos.x) > absf(delta_pos.y) else Vector2(0, signf(delta_pos.y))
		queue_redraw()


func frame() -> Vector2i:
	var row := DIRECTIONS.find(facing)
	var col := (2 if _breath >= 2.5 else 0) + int(_closed and facing != Vector2.UP)
	if _started and approach < 1.0:
		col = 4 + floori(position.distance_to(start) * 8.0 / STRIDE) % 8
	return Vector2i(col, row)


func _process(delta: float) -> void:
	if _started and approach < 1.0:
		set_approach(approach + delta * SPEED / start.distance_to(stop))
		if approach >= 1.0:
			facing = Vector2.DOWN
		return
	if not is_visible_in_tree():
		return
	var previous := frame()
	_breath = fmod(_breath + delta, 4.2)
	_blink -= delta
	if _blink <= 0:
		_closed = not _closed
		_blink = .13 if _closed else randf_range(2.7, 5.8)
	if previous != frame():
		queue_redraw()


func paint(anchor: Vector2, _progress: float, light: float) -> void:
	draw_set_transform(anchor + Vector2(0, 16), 0.0, Vector2(1, .29))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, .67))
	draw_set_transform(anchor)
	var src := Rect2(Vector2(frame()) * Vector2(32, 60), Vector2(32, 60))
	draw_texture_rect_region(SHEET, BODY, src, Color("e9e4e3").lerp(Color.WHITE, light))
