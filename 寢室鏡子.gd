extends Node2D

# 掛在臥室後牆。玻璃內的影像沿用主角的步態與朝向，鏡框以外裁掉。
const Gait = preload("res://主角步態.gd")
const House = preload("res://孤兒院.gd")
const FRAME := House.MIRROR
const MIRRORS = preload("res://素材/孤兒院/壁鏡.png")
const OVAL := Rect2(5, 32, 22, 30)
const RIM := Rect2(0, 6, 54, 74)
const GLASS := Rect2(6, 13, 42, 60)

var reflection := Node2D.new()
var _pose := Gait.new()


func _ready() -> void:
	name = "穿衣鏡"
	position = FRAME.position
	use_parent_material = true
	# 玻璃的橢圓遮罩僅裁切倒影，保留原本的互動點與換裝範圍。
	var pane := Polygon2D.new()
	pane.position = GLASS.position
	var curve := PackedVector2Array()
	for i in 32:
		curve.append((Vector2.ONE + Vector2.from_angle(TAU*i/32.)) * GLASS.size * .5)
	pane.polygon = curve
	pane.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(pane)
	# 壁鏡原作的反光較亮，先在玻璃內壓低對比，再疊主角。
	var silver := Node2D.new()
	silver.draw.connect(_draw_silver.bind(silver))
	pane.add_child(silver)
	pane.add_child(reflection)
	reflection.hide()
	reflection.draw.connect(_draw_reflection)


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


func _draw_silver(layer: Node2D) -> void:
	layer.draw_rect(Rect2(Vector2.ZERO,GLASS.size),Color("575f5ab0"))
	layer.draw_rect(Rect2(0,42,42,2),Color("42404149"))
	layer.draw_rect(Rect2(0,44,42,16),Color("483f3736"))
	layer.draw_rect(Rect2(0,0,7,60),Color("ece3c516"))


func _draw_reflection() -> void:
	_pose.draw(reflection, Vector2.ZERO, Color("#e8e8e8"))


func _draw() -> void:
	draw_texture_rect_region(MIRRORS, Rect2(RIM.position + Vector2(-2,3), RIM.size), OVAL, Color(0,0,0,.44))
	draw_texture_rect_region(MIRRORS, RIM, OVAL, Color("a9c3ce"))
