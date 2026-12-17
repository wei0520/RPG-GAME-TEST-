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
		lift := 0.0, light := Vector3.ZERO, eating := -1.0, motion := Vector2.ZERO,
		shift := Vector2.ZERO, arm := 0.0, compression := 0.0) -> void:
	var profile := is_profile(facing)
	var rear := not profile and facing.y < -.32
	var src := region(build, hair, rear).position
	var sway := Vector2(.44 * lift, 0) + shift
	var waist := Vector2(.26 * lift, 0) + shift * Vector2(.23, .78)
	var shade := ink.lightened(.08)
	var left := shade.lerp(Color(1.18, 1.15, 1.09), light.x)
	var right := shade.lerp(Color(1.18, 1.15, 1.09), light.y)
	var hem := shade.lerp(Color(1.04, 1.02, 1.0), light.z)
	var head := sway
	if eating >= 0:
		var bite := smoothstep(.26, .43, eating) * (1.0 - smoothstep(.5, .61, eating))
		var chew := sin((eating - .52) * 48.0) * smoothstep(.52, .6, eating) * (1.0 - smoothstep(.79, .87, eating))
		head += Vector2(-.65 * bite, 1.15 * bite + .36 * chew)
		if rear: _eat(canvas, eating, sway, left, true)
	if profile:
		_profile(canvas, src, head, sway, waist, left, right, hem, swing, lift, arm, compression, eating)
		return
	_strip(canvas, src, Rect2(0, 0, 32, 23), head, head, left, right, left, right)
	# 兩種體型的袖縫差一格，肩頭固定，讓衣襟和腰線不受擺臂影響。
	var seam := 10 + build
	var across := absf(facing.x) * Vector2(swing, lift).length()
	for side: int in [-1, 1]:
		var foot := motion * (-1.65 * swing * side)
		foot.y -= 2.0 * maxf(lift * side, 0.0)
		# 只讓剛落地的靴底輕壓，另一腳繼續抬起。
		if swing * side < 0.0:
			foot.y += .34 * compression
		var leg := Rect2(0 if side < 0 else 16, 43, 16, 10)
		_strip(canvas, src, leg, waist, foot, hem, hem, hem, hem)
		var sole := foot + Vector2(side * (2.8 - .32 * build) - .38, 17.65)
		_straight_boot(canvas, sole, rear, hem)
	# 正背面走動時，手臂與同側腳反向擺動。
	var near_side := -1 if facing.x >= 0.0 else 1
	for side: int in [-near_side, near_side]:
		if side == near_side:
			_strip(canvas, src, Rect2(seam, 23, 32 - 2 * seam, 20), sway, waist, left, right, hem, hem)
		if side == -1 and eating >= 0: continue
		var x := 0 if side < 0 else 32 - seam
		var sleeve := left if side < 0 else right
		# 肩線固定。肘先擺，手腕略晚，前擺微屈、後擺自然垂下。
		var reach := side * arm
		var forward := maxf(reach, 0.0)
		var back := maxf(-reach, 0.0)
		var tuck := -side * across * (1.35 if side == near_side else .65)
		var shoulder := sway + Vector2(tuck * .45, 0)
		var elbow := sway.lerp(waist, .5) + Vector2(
			tuck * .68 + facing.x * reach * .8, -.28 * forward)
		var wrist := waist + Vector2(
			tuck + facing.x * (2.35 * forward - 1.8 * back) - side * absf(facing.y) * forward * .75,
			-1.25 * forward * forward - .3 * back * back - .6 * facing.y * reach)
		_strip(canvas, src, Rect2(x, 23, seam, 10), shoulder, elbow, sleeve, sleeve, hem, hem)
		_strip(canvas, src, Rect2(x, 33, seam, 10), elbow, wrist, hem, hem, hem, hem)

	if eating >= 0 and not rear:
		_eat(canvas, eating, sway, left, false)


# 面向畫面時看到鞋頭，背對時只看到窄鞋跟。兩者都對齊褲管中心。
static func _straight_boot(canvas: CanvasItem, sole: Vector2, rear: bool, tint: Color) -> void:
	var width := 4.8 - .72 * build
	var p := sole - Vector2(width * .5, 5.0)
	var outline := Color("1b171e") * tint
	canvas.draw_rect(Rect2(p, Vector2(width, 4.3)), outline)
	canvas.draw_rect(Rect2(p + Vector2(.55, 4.25), Vector2(width - 1.1, .75)), outline)
	canvas.draw_rect(Rect2(p + Vector2(.7, .6), Vector2(width - 1.4, 3.5)), Color("422e32") * tint)
	canvas.draw_rect(Rect2(p + Vector2(.7, .6), Vector2(width - 1.4, .8)), Color("674841") * tint)
	if rear:
		canvas.draw_rect(Rect2(p + Vector2(.7, 1.4), Vector2(.7, 1.7)), Color("583c38") * tint)
		canvas.draw_rect(Rect2(p + Vector2(.7, 3.1), Vector2(width - 1.4, .9)), Color("2d2029") * tint)
	else:
		canvas.draw_rect(Rect2(p + Vector2(.6, 2.7), Vector2(width - 1.2, 1.4)), Color("60413c") * tint)
		canvas.draw_rect(Rect2(p + Vector2(1, 2.7), Vector2(1.6, .7)), Color("835d4c") * tint)


# 左向由步態鏡射。斜走也讓兩隻鞋朝行進的同一側。
static func is_profile(facing: Vector2) -> bool:
	return absf(facing.x) >= .68


# 以踝關節為基準，擺動腳從後往前越過支撐腳。停步才留小半步。
static func ankle(side: float, swing: float, lift: float, compression: float) -> Vector2:
	var idle := 1.0 - smoothstep(.0, .65, Vector2(swing, lift).length())
	var rise := maxf(0.0, lift * side)
	var x := -side * (4.65 * swing + 1.45 * idle) - .7 * rise
	var y := 17.65 - 2.9 * rise - (.46 if side < 0 else 0.0)
	if side * swing < 0.0:
		y += compression * .34
	return Vector2(x, y)


# 側面由遠到近疊畫，避免正面圖集的外八鞋尖和左右分開的褲管。
static func _profile(canvas: CanvasItem, src: Vector2, head: Vector2, sway: Vector2, waist: Vector2,
		left: Color, right: Color, hem: Color, swing: float, lift: float, arm: float,
		compression: float, eating: float) -> void:
	var seam := 10 + build
	var hip := waist + Vector2(-.45, 5.4)
	sway.x += .45
	for side in [-1.0, 1.0]:
		var foot := ankle(side, swing, lift, compression)
		var knee := hip.lerp(foot, .49) + Vector2(.25 + 2.8 * maxf(0, lift * side), -.3 * maxf(0, lift * side))
		_side_leg(canvas, hip, knee, foot, hem.darkened(.30) if side < 0 else hem)
	for near in [false, true]:
		if near:
			_strip(canvas, src, Rect2(seam, 23, 32 - 2 * seam, 20), sway, waist, left, right, hem, hem, .91)
			if eating >= 0:
				_eat(canvas, eating, sway + Vector2(2.75,0), left, false)
				break
		var reach := arm if near else -arm
		var offset := (4.1 - .45 * build) if near else (-3.25 + .45 * build)
		var upper := sway + Vector2(offset, 0)
		var elbow := sway.lerp(waist, .52) + Vector2(offset + reach * 2.25 - .38, -.25 * absf(reach))
		var wrist := waist + Vector2(offset + reach * 5.0 + 1.1, -2.25 * maxf(reach, 0.0) - .35 * absf(reach))
		var x := 0 if near else 32 - seam
		var cloth := left if near else right.darkened(.25)
		_strip(canvas, src, Rect2(x, 23, seam, 10), upper, elbow, cloth, cloth, cloth, cloth)
		_strip(canvas, src, Rect2(x, 33, seam, 10), elbow, wrist, cloth, cloth, cloth, cloth)
	# 沿用鏡中選定的髮型，側臉略朝前，保留遮臉的陰影。
	_strip(canvas, src, Rect2(0, 0, 32, 23), head + Vector2(.75, 0), head, left, right, left, right, .92)


static func _side_leg(canvas: CanvasItem, hip: Vector2, knee: Vector2, foot: Vector2, tint: Color) -> void:
	var outline := Color("1b171e") * tint
	var shadow := Color("36252e") * tint
	var cloth := Color("53393b") * tint
	var boot := Color("61423c") * tint
	var edge := Color("835d4c") * tint
	var cuff := foot - Vector2(0, 3.6)
	# 兩節褲管共用膝點，靴底始終平貼地面。
	var leg := PackedVector2Array([hip, knee, cuff])
	var width := 5.2 - build * .62
	canvas.draw_polyline(leg, outline, width)
	canvas.draw_polyline(leg, shadow, width - 1.4)
	canvas.draw_line(hip, knee, cloth, width * .4)
	canvas.draw_line(knee + Vector2(.6, 0), cuff + Vector2(.4, 0), cloth, 1.2)
	canvas.draw_rect(Rect2(foot + Vector2(-2.4,-4.6), Vector2(4.8,4.6)), outline)
	canvas.draw_rect(Rect2(foot + Vector2(1.6,-2.6), Vector2(2.3,2.6)), outline)
	canvas.draw_rect(Rect2(foot + Vector2(3.9,-1.8), Vector2(.8,1.8)), outline)
	canvas.draw_rect(Rect2(foot + Vector2(-1.6,-3.9), Vector2(3.2,3.0)), shadow)
	canvas.draw_rect(Rect2(foot + Vector2(-.8,-3.9), Vector2(2.4,2.2)), boot)
	canvas.draw_rect(Rect2(foot + Vector2(.0,-1.9), Vector2(3.9,1.0)), boot)
	canvas.draw_rect(Rect2(foot + Vector2(.8,-1.9), Vector2(1.6,.7)), edge)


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
		tl: Color, tr: Color, bl: Color, br: Color, width_scale := 1.0) -> void:
	var a := part.position
	var b := part.end
	var vertices := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var offsets := [top, top, bottom, bottom]
	var uv := PackedVector2Array()
	for i in 4:
		uv.append((src + vertices[i]) / SPRITES.get_size())
		vertices[i] = (vertices[i] - Vector2(16, 34)) * Vector2(.79 * width_scale, .68) + offsets[i]
	canvas.draw_polygon(vertices, PackedColorArray([tl, tr, br, bl]), uv, SPRITES)
