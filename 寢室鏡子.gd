extends Node2D

# 掛在臥室後牆。玻璃內的影像沿用主角的步態與朝向，鏡框以外裁掉。
const Gait = preload("res://主角步態.gd")
const House = preload("res://孤兒院.gd")
const FRAME := House.MIRROR
const GLASS := Rect2(6, 8, 42, 72)

var reflection := Node2D.new()
var _pose := Gait.new()


func _ready() -> void:
	name = "穿衣鏡"
	position = FRAME.position
	var pane := Control.new()
	pane.position = GLASS.position
	pane.size = GLASS.size
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.clip_contents = true
	add_child(pane)
	pane.add_child(reflection)
	reflection.hide()
	reflection.draw.connect(_draw_reflection)
	var polish := Node2D.new()
	polish.draw.connect(_draw_glints.bind(polish))
	add_child(polish)


func reflect_player(at: Vector2, pose: Gait) -> void:
	var dx := at.x - FRAME.get_center().x
	var depth := at.y - House.WALL_BASE
	if absf(dx) >= 34.0 or depth >= 60.0:
		reflection.hide()
		return
	var far := smoothstep(0.0, 60.0, depth)
	var facing := Vector2(pose.facing.x, -pose.facing.y)
	var changed := not reflection.visible or _pose.phase != pose.phase or _pose.weight != pose.weight or _pose.facing != facing
	reflection.show()
	reflection.position = Vector2(GLASS.size.x * .5 + dx * .72, 46.0 - 21.0 * far)
	reflection.scale = Vector2.ONE * lerpf(1.08, .72, far)
	reflection.modulate.a = .8 * (1.0 - far) * (1.0 - smoothstep(19.0, 34.0, absf(dx)))
	if changed or _pose.compression != pose.compression or _pose.lean != pose.lean:
		_pose.motion = Vector2(pose.motion.x, -pose.motion.y)
		_pose.compression = pose.compression
		_pose.lean = pose.lean
		_pose.facing = facing
		_pose.phase = pose.phase
		_pose.weight = pose.weight
		reflection.queue_redraw()


func _draw_reflection() -> void:
	_pose.draw(reflection, Vector2.ZERO, Color("#e8e8e8"))


func _draw() -> void:
	var frame := Rect2(Vector2.ZERO, FRAME.size)
	draw_rect(Rect2(Vector2(-4,4), FRAME.size + Vector2(5,3)), Color(0,0,0,.48))
	draw_rect(frame, Color("#171717"))
	draw_rect(frame.grow(-2), Color("#393939"))
	draw_rect(frame.grow(-2), Color("#777777"), false, 1.02)
	draw_rect(GLASS.grow(2), Color("#161616"))
	draw_polygon(PackedVector2Array([GLASS.position, Vector2(GLASS.end.x,GLASS.position.y),
		GLASS.end, Vector2(GLASS.position.x,GLASS.end.y)]),
		PackedColorArray([Color("#a5a5a5"), Color("#676767"), Color("#494949"), Color("#808080")]))
	draw_rect(GLASS, Color("#a8a8a8"), false, 1.0)
	# 上方的木飾與下緣鏡台。
	draw_colored_polygon(PackedVector2Array([Vector2(-1,5), Vector2(1,0), Vector2(15,-2),
		Vector2(21,-5), Vector2(33,-5), Vector2(39,-2), Vector2(53,0), Vector2(55,5)]), Color("#454545"))
	draw_polyline(PackedVector2Array([Vector2(2,.4),Vector2(15,-1.8),Vector2(21,-5),
		Vector2(33,-5),Vector2(39,-1.8),Vector2(52,.4)]), Color("#8a8a8a"), 1.03, true)
	draw_rect(Rect2(-3,84,60,6), Color("#242424"))
	draw_line(Vector2(-3,84), Vector2(57,84), Color("#898989"), 1.5)
	draw_line(Vector2(-2,89), Vector2(56,89), Color("#111111"), 1.5)


func _draw_glints(layer: Node2D) -> void:
	layer.draw_colored_polygon(PackedVector2Array([Vector2(7,35), Vector2(28,9),
		Vector2(40,9), Vector2(7,51)]), Color(1,1,1,.19))
	layer.draw_line(Vector2(8,57),Vector2(46,10),Color(1,1,1,.26),1.6,true)
	layer.draw_line(Vector2(29,78),Vector2(46,57),Color(1,1,1,.18),2.7,true)
