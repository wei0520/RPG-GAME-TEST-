extends Control
const Icons = preload("res://共用/物品圖示.gd")
const COINS := [Color("e8b64f"), Color("c5ccd7"), Color("c88354")]
## 物品欄的固定底圖。角色、物品與數值由上層的互動節點更新。
const PAPER = preload("res://素材/序章/房間紙紋.jpg")
const GOLD := Color("d4b079")
const RULE := Color("645039")
var glow := GradientTexture2D.new()


func _draw() -> void:
	draw_rect(Rect2(41, 31, 1198, 666), Color("00000090"))
	draw_rect(Rect2(45, 27, 1190, 660), Color("111111"))
	draw_rect(Rect2(52, 34, 1176, 646), Color("171614"))
	draw_rect(Rect2(342, 103, 394, 520), Color("111111"))
	draw_texture_rect(PAPER, Rect2(52, 34, 1176, 646), false, Color("947b5a0d"))
	draw_rect(Rect2(45, 27, 1190, 660), Color("392f26"), false, 3)
	draw_rect(Rect2(47, 29, 1186, 656), Color("b18e5b"), false)
	draw_rect(Rect2(53, 35, 1174, 644), RULE, false)
	for i in [-1, 1]:
		for j in [-1, 1]:
			_corner(Vector2(47 if i == 1 else 1233, 29 if j == 1 else 685), Vector2(i, j))
	for x in [342, 736]:
		draw_line(Vector2(x, 107), Vector2(x, 621), RULE)
		draw_line(Vector2(x + 3, 107), Vector2(x + 3, 621), Color("282521"))
		for y in [109, 619]:
			_gem(x, y, 3)
	for y in [99, 627]:
		_rule(71, 1209, y)
		_gem(70, y, 3)
		_gem(1210, y, 3)
	for d in [-1, 1]:
		draw_line(Vector2(640 + d * 98, 67), Vector2(640 + d * 199, 67), RULE)
		_gem(640 + d * 93, 67, 4)
		draw_line(Vector2(539 + d * 43, 133), Vector2(539 + d * 166, 133), RULE)
		_gem(539 + d * 41, 133, 3)
	_rule(85, 313, 157)
	_rule(85, 313, 423)
	_gem(199, 423, 3)
	for i in 5:
		_gem(92, 286 + i * 26, 3, Color("b39568"))
		for j in 10:
			draw_rect(Rect2(165 + 6 * j, 287 + i * 26, 1, 1), RULE)
	_arch()
	draw_rect(Rect2(770, 347, 429, 55), Color("0e0c0a88"))
	for i in COINS.size():
		_coin(Vector2(783 + i * 145, 359), COINS[i], i)
	_rule(770, 1199, 346)
	_rule(770, 1199, 403)
	for x in [913, 1058]:
		draw_line(Vector2(x, 363), Vector2(x, 386), RULE)
	draw_rect(Rect2(771, 423, 427, 182), Color("11100ed0"))
	_rule(771, 1198, 423)
	_rule(771, 1198, 605)
	_rule(792, 1176, 510)
	_gem(84, 653, 5)


func _rule(x: float, end: float, y: float) -> void:
	draw_line(Vector2(x, y), Vector2(end, y), RULE)


func _gem(x: float, y: float, r: float, tint := GOLD) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y), Vector2(x,y-r), Vector2(x+r,y), Vector2(x,y+r)]), tint)


func _corner(at: Vector2, direction: Vector2) -> void:
	draw_set_transform(at, 0, direction)
	var points := PackedVector2Array([Vector2(0,42), Vector2(5,23), Vector2(5,12), Vector2(17,12),
		Vector2(21,8), Vector2(12,8), Vector2(8,12), Vector2(8,21), Vector2(12,17)])
	draw_polyline(points, GOLD, 1, true)
	for k in points.size():
		points[k] = Vector2(points[k].y, points[k].x)
	draw_polyline(points, GOLD, 1, true)
	_gem(5, 5, 4)
	_gem(5, 5, 2, Color("30241c"))
	draw_set_transform(Vector2.ZERO)


func _coin(at: Vector2, col: Color, kind: int) -> void:
	var palette := [Color.TRANSPARENT, Color("191618"), col.darkened(.68), col.darkened(.42), col.darkened(.18), col, col.lightened(.63)]
	for v in 16:
		for u in 16:
			var index := int(Icons.PIXELS[Icons.SILVER][v][u])
			if not index:
				continue
			if kind != 1 and Vector2(u - 7, v - 7).length() < 4.45:
				index = 3
				if kind == 0 and (u == 7 or v == 7 or absi(u - 7) + absi(v - 7) < 3):
					index = 6
				if kind == 2 and maxi(absi(u - 7), absi(v - 7)) == 2:
					index = 5
			draw_rect(Rect2(at + Vector2(u, v) * 2, Vector2(2, 2)), palette[index])


func _arch() -> void:
	var mid := Vector2(539, 288)
	for radius in [105, 99, 89]:
		var shade := Color("6e593b") if radius == 99 else Color("39342b")
		draw_arc(mid, radius, PI, TAU, 96, shade, 1, true)
		for d in [-1, 1]:
			var x: float = 539 + radius * d
			draw_line(Vector2(x, 288), Vector2(x, 546), shade)
	for i in 48:
		var v := Vector2.from_angle(-i * PI / 48.0)
		draw_line(mid + v * 94, mid + v * (99 if i % 4 == 0 else 96), Color("90734c"), 1, true)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5, .5)
	glow.fill_to = Vector2(1, .5)
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color("c6985450"), Color("c6985400")])
	draw_texture_rect(glow, Rect2(365, 190, 348, 360), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 391
	for i in 85:
		var pt := Vector2(rng.randf_range(454,624), rng.randf_range(227,532))
		if pt.y > 268 or absf(pt.x - 539) < 50:
			_gem(pt.x, pt.y, rng.randf_range(.5,1.5), Color(GOLD, rng.randf_range(.12,.5)))
	for x in [434, 644]:
		for y in [288, 510]:
			_gem(x, y, 5, RULE)
			_gem(x, y, 2)
	_gem(539, 182, 9)
	_gem(539, 182, 6, Color("211d17"))
	_gem(539, 182, 3)
	draw_set_transform(Vector2(539,512), 0, Vector2(1,.18))
	draw_circle(Vector2.ZERO, 78, Color("080706cc"))
	draw_arc(Vector2.ZERO, 91, 0, TAU, 100, RULE, 1.6, true)
	draw_set_transform(Vector2.ZERO)
