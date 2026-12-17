extends Control
const Icons = preload("res://共用/物品圖示.gd")
const COINS := [Color("e8b64f"), Color("c5ccd7"), Color("c88354")]
## 物品欄的固定底圖。角色、物品與數值由上層的互動節點更新。
const PAPER = preload("res://素材/序章/房間紙紋.jpg")
const RULE := Color("938e8173")


func _draw() -> void:
	var paper := Rect2(45, 27, 1190, 608)
	draw_rect(paper.grow(4), Color("07080749"))
	draw_rect(paper, Color("101212ce"))
	draw_texture_rect(PAPER, paper, false, Color("ceccc115"))
	# 固定纖維分布，漸淡至內側，避免重繪時閃爍。
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	for i in 1600:
		var along := rng.randf()
		var depth := rng.randf() * rng.randf() * 30
		var p := Vector2(along * paper.size.x, depth)
		if i % 3 == 0:
			p = Vector2(depth, along * paper.size.y)
		p = paper.position + p if i % 2 == 0 else paper.end - p
		var tint := Color("d8cdb8") if rng.randf() < .55 else Color.BLACK
		tint.a = rng.randf_range(.025, .095) * (1.0 - depth / 30.0)
		draw_rect(Rect2(p.floor(), Vector2(2 if i % 5 == 0 else 1, 1)), tint)
	_worn_edge(paper.position, Vector2.RIGHT, paper.size.x)
	_worn_edge(paper.end, Vector2.LEFT, paper.size.x)
	_worn_edge(paper.position, Vector2.DOWN, paper.size.y)
	_worn_edge(paper.end, Vector2.UP, paper.size.y)
	for x in [342, 736]:
		draw_line(Vector2(x, 109), Vector2(x, 611), RULE)
	_rule(72, 1208, 99)
	for x in [45, 1235]:
		for y in [27, 635]:
			var corner := Vector2(x, y)
			var ink := Color("c6bda8")
			draw_line(corner, corner + Vector2(26 if x == 45 else -26, 0), ink, 2)
			draw_line(corner, corner + Vector2(0, 26 if y == 27 else -26), ink, 2)
	_rule(85, 313, 157)
	_rule(85, 313, 423)
	for i in 5:
		draw_line(Vector2(86, 318 + i * 23), Vector2(96, 318 + i * 23), RULE)
	draw_set_transform(Vector2(539, 510), 0, Vector2(1, .15))
	for i in 8:
		draw_circle(Vector2.ZERO, 81 - i * 7, Color("00000028"))
	draw_set_transform(Vector2.ZERO)
	_rule(770, 1199, 559)
	for i in COINS.size():
		_coin(Vector2(783 + i * 145, 577), COINS[i], i)
	for x in [913, 1058]:
		draw_line(Vector2(x, 583), Vector2(x, 603), RULE)


func _worn_edge(start: Vector2, direction: Vector2, length: float) -> void:
	var ink := Color("a39d8c91")
	var offset := 0.0
	var reverse := direction.x + direction.y < 0
	for gap: float in [33.0, length * .22, length * .54, length * .79, length - 43.0]:
		var stop := roundf(gap) + (8.0 if reverse else 0.0)
		draw_line(start + direction * offset, start + direction * stop, ink)
		draw_line(start + direction * (stop - 12), start + direction * stop, Color("c3b49a44"), 2)
		offset = stop + 2.0
	draw_line(start + direction * offset, start + direction * length, ink)


func _rule(x: float, end: float, y: float) -> void:
	draw_line(Vector2(x, y), Vector2(end, y), RULE)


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
