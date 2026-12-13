extends RefCounted

# 人物以右側為基準，左右鏡射交給場景。坐姿、行走和教學使用同一套衣著與比例。
# 所有點位都是人物中心的相對座標，鞋底維持在 y = 17 附近。
static func draw(canvas: CanvasItem, facing: Vector2, ink: Color, swing := 0.0, lift := 0.0, weight := 0.0, eyes_closed := false) -> void:
	var profile := facing.x
	var body := Vector2(.68 * profile * weight + .47 * swing * (1.0 - profile), -1.05 * lift * lift)
	_leg(canvas, body, facing, 1.0, swing, lift, ink.darkened(.14 * profile))
	_leg(canvas, body, facing, -1.0, swing, lift, ink)
	_arm(canvas, body, facing, 1.0, swing, ink.darkened(.16 * profile))
	_vest(canvas, body, facing, swing, weight, ink)
	_arm(canvas, body, facing, -1.0, swing, ink)
	_head(canvas, body + Vector2(.65 * profile * weight, -13.28 - .2 * lift), facing, ink, eyes_closed)


static func _shape(c: CanvasItem, path: PackedVector2Array, fill: Color, edge: Color, width := .68) -> void:
	c.draw_colored_polygon(path, fill)
	path.append(path[0])
	c.draw_polyline(path, edge, width, true)


static func _leg(c: CanvasItem, body: Vector2, face: Vector2, side: float, swing: float, lift: float, ink: Color) -> void:
	var stride := side * swing
	var raised := maxf(0, -side * lift)
	var hip := body + Vector2(side * (2.31 - face.x * 1.27), 4.08)
	var ankle := Vector2(side * (3.81 - 2.04 * face.x) + face.x * stride * 5.63,
		14.0 + 2.45 * face.y * stride - 3.1 * raised)
	var bend := maxf(0.0, stride * .32) + raised
	var knee := hip.lerp(ankle, .55) + Vector2(face.x * (.43 + 1.72 * bend), -.61 * bend)
	# 長褲收在踝靴裡，膝、腳跟與腳尖各自移動。
	_shape(c, PackedVector2Array([
		hip + Vector2(-2.58,-.6), hip + Vector2(2.6,-.6), knee + Vector2(2.22,-.5),
		ankle + Vector2(1.63,0), ankle + Vector2(-1.72,0), knee + Vector2(-2.26,.24)
	]), ink.darkened(.72), ink.darkened(.44), .70)
	c.draw_line(hip + Vector2(-1.45,1.6), knee + Vector2(-1.16,-.43), ink.darkened(.61), .88, true)
	var front := side * (1.0 - face.x) + face.x * 1.7
	var boot := Transform2D(0, ankle)
	_shape(c, boot * PackedVector2Array([
		Vector2(-1.82, -1.51), Vector2(1.85, -1.51), Vector2(1.9, .5),
		Vector2(1.88 + front, 1.26), Vector2(2.43 + front, 2.11), Vector2(2.14 + front, 2.76), Vector2(1.32 + front, 3.02),
		Vector2(-1.73 + minf(front, 0), 2.99), Vector2(-2.25 + minf(front, 0), 2.34), Vector2(-2.1 + minf(front, 0), 1.57),
		Vector2(-1.85, .41)
	]), ink.darkened(.82), ink.darkened(.43), .68)
	c.draw_line(ankle + Vector2(-1.8,-.7), ankle + Vector2(1.7,-.86), ink.darkened(.53), .82, true)
	c.draw_line(ankle + Vector2(front - .5,1.34), ankle + Vector2(front + 1.14,1.54), ink.darkened(.58), .63, true)


static func _arm(c: CanvasItem, body: Vector2, face: Vector2, side: float, swing: float, ink: Color) -> void:
	var reach := -swing * side
	var shoulder := body + Vector2(side * (5.2 - face.x * 3.12), -4.68)
	var elbow := shoulder + Vector2(side * (1.96 - 1.45 * face.x) + face.x * (2.71 * reach - .72),
		5.13 - .64 * absf(reach))
	var hand := shoulder + Vector2(side * (2.67 - 1.86 * face.x) + face.x * (5.85 * reach + .74),
		10.16 + face.y * reach * 1.55 - absf(reach) * 1.97)
	var skin := ink.darkened(.2)
	var arm := Transform2D(Vector2.DOWN.angle_to(hand - elbow), elbow)
	_shape(c, arm * PackedVector2Array([
		Vector2(-1.53,0), Vector2(1.58,0), Vector2(1.08,3.3), Vector2(1.37,4.68),
		Vector2(.61,5.65), Vector2(-.63,5.44), Vector2(-1.28,4.4), Vector2(-1.05,3.0)
	]), skin.darkened(.11), ink.darkened(.28), .55)
	c.draw_line(elbow + Vector2(-.83,1.38), hand + Vector2(-.6,-.45), skin, .86, true)
	# 襯衫上臂略鬆，袖口在手肘處反摺。
	var sleeve := Transform2D(Vector2.DOWN.angle_to(elbow - shoulder), shoulder)
	_shape(c, sleeve * PackedVector2Array([
		Vector2(-2.31,.25), Vector2(-1.78,-1.18), Vector2(-.4,-1.86),
		Vector2(1.33,-1.55), Vector2(2.11,-.5), Vector2(2.37,2.33), Vector2(1.92,4.68),
		Vector2(1.59,5.32), Vector2(-1.95,5.32), Vector2(-2.38,3.21)
	]), ink.darkened(.31), ink.darkened(.18), .62)
	c.draw_colored_polygon(sleeve * PackedVector2Array([
		Vector2(-1.44,-.82), Vector2(-.26,-1.31), Vector2(.49,.73), Vector2(-.72,3.94), Vector2(-1.79,2.3)
	]), ink.darkened(.19))
	c.draw_line(sleeve * Vector2(-1.94,4.09), sleeve * Vector2(1.88,4.33), ink.darkened(.55), .75, true)
	c.draw_line(sleeve * Vector2(-2.04,5.09), sleeve * Vector2(2.06,5.33), ink.darkened(.095), 1.27, true)


static func _vest(c: CanvasItem, body: Vector2, face: Vector2, swing: float, weight: float, ink: Color) -> void:
	var w := 5.35 - face.x * 1.18
	var hem := -.7 * face.x * weight + .36 * swing
	var t := Transform2D(0, body)
	var cut := 2.98 * face.x
	_shape(c, t * PackedVector2Array([
		Vector2(-w,-5.51), Vector2(-3.7,-7.2), Vector2(3.6,-7.2), Vector2(w,-5.54),
		Vector2(w - .58,1.8), Vector2(w + .18 + hem,4.66 - .36 * swing),
		Vector2(hem + .64,5.44), Vector2(-w - .31 + hem,4.94 + .36 * swing), Vector2(-w + .51,1.34)
	]), ink.darkened(.655), ink.darkened(.36), .71)
	c.draw_colored_polygon(t * PackedVector2Array([
		Vector2(-w + 1.69,-5.3), Vector2(-1.12, -5.38), Vector2(.06, -1.05),
		Vector2(-.68, 3.17), Vector2(-w + 1.14, 3.01)
	]), ink.darkened(.57))
	c.draw_line(body + Vector2(-w + .28,3.12), body + Vector2(w - .13,2.96), ink.darkened(.80), 1.23, true)
	# 後領與前襟的深淺隨轉身變化。
	var back := smoothstep(-.12, .68, -face.y)
	var notch := body + Vector2(cut, lerpf(-1.77, -5.67, back))
	_shape(c, PackedVector2Array([
		body + Vector2(-3.14, -6.63), body + Vector2(.12,-8.4),
		body + Vector2(3.21, -6.44), notch
	]), ink.darkened(.11), ink.darkened(.29), .63)
	if back < .87:
		var seam := ink.darkened(.8)
		# 左右衣領交疊，中央開口留出深色陰影。
		var fold := body + Vector2(cut * .74, -4.33)
		c.draw_line(body + Vector2(-2.49, -6.45), fold, ink.darkened(.48), .71, true)
		c.draw_line(fold, body + Vector2(2.73,-6.36), ink.darkened(.37), .72, true)
		c.draw_line(fold, notch, ink.darkened(.38), .68, true)
		c.draw_line(notch, body + Vector2(cut + hem,4.8), seam, .75, true)
		c.draw_circle(body + Vector2(cut - .78,1.03), .58, ink.darkened(.19 + .35 * back), true, -1, true)
		c.draw_line(body + Vector2(cut - 1.02, 3.09), body + Vector2(cut + .84,3.09), ink.darkened(.36), .74, true)

# 髮頂的圓弧和頸後碎髮不隨頭部朝向改變，鬢髮、額髮與耳朵隨臉轉動。
static var _hair := PackedVector2Array([
	Vector2(-7.48,-.72), Vector2(-7.49,-2.29), Vector2(-6.87,-4.15), Vector2(-5.55,-5.91),
	Vector2(-3.16,-7.21), Vector2(-.94,-7.86), Vector2(1.1,-7.65), Vector2(1.96,-7.14),
	Vector2(3.53,-7.35), Vector2(5.4,-6.07), Vector2(6.59,-4.08), Vector2(7.26,-2.23),
	Vector2(7.45,-.17), Vector2(6.79,-.74), Vector2(6.61,1.52), Vector2(5.87,3.05),
	Vector2(6.0,4.1), Vector2(4.9,3.6), Vector2(3.44,5.57), Vector2(2.73,5.13),
	Vector2(1.34,6.07), Vector2(-.64,5.83), Vector2(-1.48,6.17), Vector2(-3.53,5.22),
	Vector2(-4.92,3.84), Vector2(-5.97,4.36), Vector2(-5.96,2.86), Vector2(-6.82,1.34),
	Vector2(-7.13,-.01), Vector2(-7.56,.42)
])


static func _head(c: CanvasItem, origin: Vector2, face: Vector2, ink: Color, closed: bool) -> void:
	var x := face.x
	var away := smoothstep(.04,.73,-face.y)
	var t := Transform2D(0, origin)
	var hair := ink.darkened(.738)
	var rim := ink.darkened(.44)
	var shine := ink.darkened(.52)
	var skin := ink.darkened(.105 + .28 * away)
	# 後髮先畫，側臉的耳鼻輪廓才能露出來。
	_shape(c, t * _hair, hair.darkened(.18), rim, .76)
	c.draw_polyline(t * _hair.slice(1, 11), ink.darkened(.29), .74, true)
	if away < .97:
		var left := -5.78 + 5.32 * x
		var right := 5.76 + 1.12 * x
		var chin := 3.85 * x
		var cheek := t * PackedVector2Array([
			Vector2(left,-2.95), Vector2(right - .55,-3.32), Vector2(right,-.26),
			Vector2(right + .62 * x, .77), Vector2(right - .1, 1.18),
			Vector2(right - .46, 2.93), Vector2(right - 1.49, 4.11),
			Vector2(chin + .33,5.37), Vector2(chin - .9,5.31),
			Vector2(left + 1.31,3.71), Vector2(left + .24,2.4), Vector2(left,-.12)])
		_shape(c, cheek, skin, skin.darkened(.16), .54)
		c.draw_colored_polygon(t * PackedVector2Array([
			Vector2(left,-1.25), Vector2(left + 1.1,.97), Vector2(left + 1.57,3.14),
			Vector2(chin - .4,5.13), Vector2(left + 1.27,3.67), Vector2(left + .28,2.34)
		]), skin.darkened(.138))
		var ear := origin + Vector2(left - .03,1.33)
		c.draw_circle(ear,1.28,skin.darkened(.14),true,-1,true)
		c.draw_line(ear + Vector2(-.57,-.39), ear + Vector2(.12,.4), skin.darkened(.32), .68, true)
		_eye(c, origin + Vector2(-2.41 + 6.34 * x, .79), ink, closed)
		if x < .77:
			_eye(c, origin + Vector2(2.38 + 3.28 * x, .77), ink, closed)
		var lip := origin + Vector2(4.76 * x, 3.25)
		c.draw_line(lip - Vector2(.58,0), lip + Vector2(.54,-.09), skin.darkened(.36), .48, true)
		# 自然偏分，鬢角沿耳前收起，保留額頭與眼睛之間的空白。
		var part := 1.56 + 3.47 * x
		var bangs := t * PackedVector2Array([
			Vector2(-7.06,-1.87), Vector2(-5.66,-4.71), Vector2(-1.21,-6.81),
			Vector2(2.4,-6.46), Vector2(5.35,-4.81), Vector2(6.92,-2.29), Vector2(6.84,-.24),
			Vector2(5.23 + 1.12*x,-.81), Vector2(part + .63,-2.31), Vector2(part,-3.14),
			Vector2(part - .61,-2.13), Vector2(part - 2.22,-1.04), Vector2(part - 1.87,-2.15),
			Vector2(part - 3.35,-1.21), Vector2(left + 1.42,-.57),
			Vector2(left + .86,.47), Vector2(left + .53,1.45), Vector2(left - .20,.17),
			Vector2(-6.68 - .18*x,-.41)])
		c.draw_colored_polygon(bangs, hair)
		c.draw_polyline(bangs.slice(6,17), ink.darkened(.74), .51, true)
		c.draw_colored_polygon(t * PackedVector2Array([
			Vector2(-6.19,-.48), Vector2(-4.83,-3.32), Vector2(-2.46,-4.67),
			Vector2(part - .72,-5.86), Vector2(part - 1.75,-4.36),
			Vector2(-2.4 + 2.6 * x,-2.48), Vector2(-1.64 + 2.6 * x,-3.69),
			Vector2(-4.12 + 1.2 * x,-2.17), Vector2(-5.18,-.6)]), ink.darkened(.644))
		c.draw_polyline(t * PackedVector2Array([Vector2(-5.9, 1.05), Vector2(-5.35,-.56),
			Vector2(-4.25 + x,-1.91)]), ink.darkened(.57), .63, true)
	else:
		c.draw_colored_polygon(t * _hair, hair)
		c.draw_polyline(t * PackedVector2Array([Vector2(-5.1,.65), Vector2(-3.96,2.62),
			Vector2(-2.15,3.66), Vector2(-2.4,2.19), Vector2(-.46,3.83), Vector2(.48,4.2)]),
			ink.darkened(.64), .77, true)
	# 頂部只保留兩筆柔和的反光。
	c.draw_colored_polygon(t * PackedVector2Array([
		Vector2(-6.33,-2.35), Vector2(-5.05,-4.59), Vector2(-3.19,-5.64),
		Vector2(-.98,-6.32), Vector2(.44,-6.21), Vector2(-1.01,-5.66),
		Vector2(-2.68,-4.82), Vector2(-2.55,-5.26), Vector2(-4.45,-3.84),
		Vector2(-4.33,-4.48)]), shine)
	c.draw_polyline(t * PackedVector2Array([Vector2(3.19,-5.73), Vector2(4.76,-4.71),
		Vector2(5.7,-3.36)]), ink.darkened(.55), .79, true)


static func _eye(c: CanvasItem, point: Vector2, ink: Color, closed: bool) -> void:
	var dark := ink.darkened(.845)
	if closed:
		c.draw_line(point - Vector2(.85,0), point + Vector2(.91,.15), dark, .92, true)
		return
	c.draw_line(point - Vector2(.86,.43), point + Vector2(.81,-.39), dark, .65, true)
	c.draw_line(point - Vector2(.04,.46), point + Vector2(.03,.88), dark, .99, true)
	c.draw_circle(point + Vector2(.21,.38), .18, ink.darkened(.51), true, -1, true)
