extends Node2D

# 第七版，單格 32×60。正面和右側各六格，最後四格為快步。
const SHEET := preload("res://NPC/001_崔絲/場景動作.png")
const CELL := Vector2(32, 60)
const BODY := Rect2(-12.64, -23.12, 25.28, 40.8)
enum Pose { REST = 0, RISE = 2, DIP = 4 }
const POSES := {
	"": Pose.REST, "平常": Pose.REST, "難過": Pose.DIP, "擔憂": Pose.DIP,
	"開心": Pose.RISE, "生氣": Pose.DIP, "安撫": Pose.REST,
}

var expression := ""
var facing := Vector2.LEFT
var _breath := 0.0
var _blink_in := 2.3
var _eyes_closed := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func change(mood: String) -> void:
	expression = mood if POSES.has(mood) else ""
	queue_redraw()


func face(offset: Vector2) -> void:
	# 主角走到身前才轉正面，臨界處留一點距離，避免斜走時反覆切換。
	var side_limit := absf(offset.x) * (1.0 if facing == Vector2.DOWN else 1.25)
	var next := Vector2.DOWN if offset.y > side_limit else Vector2.LEFT if offset.x <= 0 else Vector2.RIGHT
	if facing != next:
		facing = next
		queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var before := frame_for(0.0)
	_breath = fmod(_breath + delta, 3.6)
	_blink_in -= delta
	if _blink_in <= 0.0:
		_eyes_closed = not _eyes_closed
		_blink_in = .12 if _eyes_closed else _rng.randf_range(2.6, 5.4)
	if frame_for(0.0) != before:
		queue_redraw()


func frame_for(progress: float) -> int:
	if progress > 0.0 and progress < 1.0:
		# 換腳、右腳落地、換腳、左腳落地。接觸點與三次腳步聲同步。
		return 12 + mini(5, floori(progress * 6.0 + .04)) % 4
	var base := 0 if facing == Vector2.DOWN else 6
	var pose: int = POSES[expression]
	if pose == Pose.REST and _breath >= 2.2:
		pose = Pose.RISE
	return base + pose + int(_eyes_closed)


func paint(at: Vector2, progress: float, light: float) -> void:
	draw_set_transform(at + Vector2(0, 16), 0.0, Vector2(1, .29))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, .67))
	draw_set_transform(at, 0.0, Vector2(-1 if facing == Vector2.LEFT else 1, 1))
	var src := Rect2(Vector2(frame_for(progress) * CELL.x, 0), CELL)
	draw_texture_rect_region(SHEET, BODY, src, Color("e9e4e3").lerp(Color.WHITE, light))
	draw_set_transform(Vector2.ZERO)
