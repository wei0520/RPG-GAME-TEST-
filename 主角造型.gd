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


# 腳底對齊原步態的 y=17，沿用左右轉向、抬腳與腳步聲的相位。
static func draw(canvas: CanvasItem, facing: Vector2, ink: Color, swing := 0.0, lift := 0.0, weight := 0.0, _closed := false) -> void:
	var back := facing.y < -.32
	var src := region(build, hair, back).position
	var bob := roundf(-1.25 * lift * lift)
	var turn := facing.x * weight
	var shade := ink.lightened(.08)
	# 小人分成頭、軀幹、雙袖與雙腿。面向左右時前後腳有水平間距。
	for side: int in [-1, 1]:
		var x := 0 if side == -1 else 16
		var step := swing * side
		var foot := Vector2(step * 3.6 * facing.x, step * .9 * facing.y - maxf(lift * side, 0) * 2.2)
		_part(canvas, src, Rect2(x, 42, 16, 18), foot, shade)
	var sleeve := 10 if build == 0 else 11
	_part(canvas, src, Rect2(sleeve, 23, 32 - 2 * sleeve, 22), Vector2(0, bob), shade)
	for side: int in [-1, 1]:
		var x := 0 if side == -1 else 32 - sleeve
		_part(canvas, src, Rect2(x, 23, sleeve, 22), Vector2(0, bob - side * swing * 1.25), shade)
	_part(canvas, src, Rect2(0, 0, 32, 25), Vector2(turn * .6, bob), shade)


static func _part(canvas: CanvasItem, src: Vector2, part: Rect2, shift: Vector2, shade: Color) -> void:
	var dest := Rect2((part.position - Vector2(16, 34)) * Vector2(.79, .68) + shift, part.size * Vector2(.79, .68))
	canvas.draw_texture_rect_region(SPRITES, dest, Rect2(src + part.position, part.size), shade)
