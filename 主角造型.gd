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
		lift := 0.0, light := Vector3.ZERO, eating := -1.0) -> void:
	var src := region(build, hair, facing.y < -.32).position
	var sway := Vector2(.48 * lift, -.85 * lift * lift)
	var waist := Vector2(.28 * lift, -.38 * lift * lift)
	var shade := ink.lightened(.08)
	var left := shade.lerp(Color(1.18, 1.15, 1.09), light.x)
	var right := shade.lerp(Color(1.18, 1.15, 1.09), light.y)
	var hem := shade.lerp(Color(1.04, 1.02, 1.0), light.z)
	var head := sway
	var rear := facing.y < -.32
	if eating >= 0:
		var bite := smoothstep(.26, .43, eating) * (1.0 - smoothstep(.5, .61, eating))
		var chew := sin((eating - .52) * 48.0) * smoothstep(.52, .6, eating) * (1.0 - smoothstep(.79, .87, eating))
		head += Vector2(-.65 * bite, 1.15 * bite + .36 * chew)
		if rear: _eat(canvas, eating, sway, left, true)
	_strip(canvas, src, Rect2(0, 0, 32, 23), head, head, left, right, left, right)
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
		if side == -1 and eating >= 0: continue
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

	if eating >= 0 and not rear:
		_eat(canvas, eating, sway, left, false)


# 以肩、肘及持物手的位置畫出捲袖和手掌。腳步、鏡射、髮型沿用場景角色。
static func _eat(canvas: CanvasItem, phase: float, shoulder: Vector2, tint: Color, rear: bool) -> void:
	var up := smoothstep(.09, .38, phase) * (1.0 - smoothstep(.68, .94, phase))
	var dip := smoothstep(.38, .50, phase) * (1.0 - smoothstep(.54, .68, phase))
	var elbow := (shoulder + Vector2(-7.0 - 1.7 * up, .8 - 1.6 * up)).round()
	var wrist := (shoulder + Vector2(-6.0 + (0.0 if rear else 4.0) * up, 3.7 - 11.0 * up + 1.1 * dip)).round()
	var edge := Color("#39292a") * tint
	var cloth := Color("#ae9177") * tint
	var skin := Color("#d9a278") * tint
	var top := (shoulder + Vector2(-6.0, -5.0)).round()
	for segment in [[top, elbow], [elbow, wrist]]:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var n := maxi(1, ceili(a.distance_to(b)))
		for layer in 2:
			var size := 4 if layer == 0 else 2
			for j in n + 1:
				var p := a.lerp(b, float(j) / n).round()
				canvas.draw_rect(Rect2(p - Vector2.ONE * size * .5, Vector2.ONE * size), edge if layer == 0 else cloth)
	if phase > .07 and phase < .94:
		var bread := preload("res://共用/物品圖示.gd").icon(&"bread")
		var amount := 9 if phase < .46 else 7
		var center := wrist + Vector2(-1 if rear else 1, -2)
		canvas.draw_texture_rect(bread, Rect2((center - Vector2.ONE * amount * .5).round(), Vector2.ONE * amount), false)
	canvas.draw_rect(Rect2(wrist + Vector2(-2, -1), Vector2(4, 3)), edge)
	canvas.draw_rect(Rect2(wrist + Vector2(-1, -1), Vector2(2, 2)), skin)
	if not rear:
		for i in 3:
			var t := (phase - .44 - i * .037) * 4.8
			if t >= 0 and t < 1:
				var at := Vector2(-1 - i * 1.7 + (i - 1) * t * 3.0, -9 + 14 * t * t)
				canvas.draw_rect(Rect2(at.round(), Vector2.ONE), Color("#f1bc66", 1 - t * t))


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
