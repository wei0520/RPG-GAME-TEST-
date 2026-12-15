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
	# 兩種體型的袖縫差一格，肩頭固定，讓衣襟和腰線不受擺臂影響。
	var seam := 10 + build
	var across := absf(facing.x) * Vector2(swing, lift).length()
	for side: int in [-1, 1]:
		var foot := Vector2(1.65 * facing.x * swing * side,
			1.65 * facing.y * swing * side - 2.0 * maxf(lift * side, 0.0))
		var leg := Rect2(0 if side < 0 else 16, 43, 16, 17)
		_strip(canvas, src, leg, waist, foot, hem, hem, hem, hem)
	# 橫走時遠側手從衣身後露出，近側手在身前掠過。
	var near_side := -1 if facing.x >= 0.0 else 1
	for side: int in [-near_side, near_side]:
		if side == near_side:
			_strip(canvas, src, Rect2(seam, 23, 32 - 2 * seam, 20), sway, waist, left, right, hem, hem)
		var x := 0 if side < 0 else 32 - seam
		var sleeve := left if side < 0 else right
		# 肩線固定。肘先擺，手腕略晚，前擺微屈、後擺自然垂下。
		var reach := -side * (.98 * swing + .18 * lift)
		var forward := maxf(reach, 0.0)
		var back := maxf(-reach, 0.0)
		var tuck := -side * across * (1.35 if side == near_side else .65)
		var shoulder := sway + Vector2(tuck * .45, 0)
		var elbow := sway.lerp(waist, .5) + Vector2(
			tuck * .68 - facing.x * side * swing * .8, -.28 * forward)
		var wrist := waist + Vector2(
			tuck + facing.x * (2.35 * forward - 1.8 * back) - side * absf(facing.y) * forward * .75,
			-1.25 * forward * forward - .3 * back * back - .6 * facing.y * reach)
		_strip(canvas, src, Rect2(x, 23, seam, 10), shoulder, elbow, sleeve, sleeve, hem, hem)
		_strip(canvas, src, Rect2(x, 33, seam, 10), elbow, wrist, hem, hem, hem, hem)


static func _strip(canvas: CanvasItem, src: Vector2, part: Rect2, top: Vector2, bottom: Vector2,
		tl: Color, tr: Color, bl: Color, br: Color) -> void:
	var a := part.position
	var b := part.end
	var vertices := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var offsets := [top, top, bottom, bottom]
	var uv := PackedVector2Array()
	for i in 4:
		uv.append((src + vertices[i]) / SPRITES.get_size())
		vertices[i] = (vertices[i] - Vector2(16, 34)) * Vector2(.79, .68) + offsets[i]
	canvas.draw_polygon(vertices, PackedColorArray([tl, tr, br, bl]), uv, SPRITES)
