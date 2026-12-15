extends RefCounted

# 本次遊戲共用，進入新遊戲重設。圖集欄位依序對應八款髮型。
const PORTRAITS = preload("res://素材/主角/鏡中立繪.png")
const SPRITES = preload("res://素材/主角/場景造型.png")
const SIZE := Vector2(32, 60)
const BUST := Vector2(160, 192)
static var build := 0
static var hair := 0


static func select(body_index: int, hair_index: int) -> void:
	build = clampi(body_index, 0, 1)
	hair = clampi(hair_index, 0, 7)


static func region(type: int, style: int, back := false) -> Rect2:
	return Rect2(Vector2(style, type + (2 if back else 0)) * SIZE, SIZE)


# 鏡中與場景使用相同的接縫。後腦和衣領共用肩線，褲管在腰線固定。
static func draw(canvas: CanvasItem, facing: Vector2, ink: Color, swing := 0.0,
		lift := 0.0, light := Vector3.ZERO) -> void:
	var src := region(build, hair, facing.y < -.32).position
	var sway := Vector2(.48 * lift, -.85 * lift * lift)
	var waist := Vector2(.28 * lift, -.38 * lift * lift)
	var shade := ink.lightened(.08)
	var left := shade.lerp(Color(1.18, 1.15, 1.09), light.x)
	var right := shade.lerp(Color(1.18, 1.15, 1.09), light.y)
	var hem := shade.lerp(Color(1.04, 1.02, 1.0), light.z)
	_strip(canvas, src, Rect2(0, 0, 32, 23), sway, sway, left, right, left, right)
	# 肩膀與跨出的腿反向擺動，手臂和軀幹共享邊緣。
	var roll := Vector2(0, swing * .85)
	_strip(canvas, src, Rect2(0, 23, 32, 12), sway, waist, left, right, hem, hem, Vector2.ZERO, roll)
	_strip(canvas, src, Rect2(0, 35, 32, 8), waist, waist, hem, hem, hem, hem, roll)
	for side: int in [-1, 1]:
		var foot := Vector2(3.2 * facing.x * swing * side,
			1.65 * facing.y * swing * side - 2.0 * maxf(lift * side, 0.0))
		var leg := Rect2(0 if side < 0 else 16, 43, 16, 17)
		_strip(canvas, src, leg, waist, foot, hem, hem, hem, hem)


static func _strip(canvas: CanvasItem, src: Vector2, part: Rect2, top: Vector2, bottom: Vector2,
		tl: Color, tr: Color, bl: Color, br: Color,
		top_roll := Vector2.ZERO, bottom_roll := Vector2.ZERO) -> void:
	var a := part.position
	var b := part.end
	var vertices := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var offsets := [top - top_roll, top + top_roll, bottom + bottom_roll, bottom - bottom_roll]
	var uv := PackedVector2Array()
	for i in 4:
		uv.append((src + vertices[i]) / SPRITES.get_size())
		vertices[i] = (vertices[i] - Vector2(16, 34)) * Vector2(.79, .68) + offsets[i]
	canvas.draw_polygon(vertices, PackedColorArray([tl, tr, br, bl]), uv, SPRITES)
