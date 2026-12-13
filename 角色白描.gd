extends RefCounted

const Encounter = preload("res://戰鬥與讀條.gd")
const TrissMotion = preload("res://NPC/001_崔絲/場景動作.gd")
const Appearance = preload("res://主角造型.gd")
const UNARMED := -1


static func traveler(canvas: CanvasItem, at: Vector2, weapon: int, tint: Color, facing := 1.0, fallen := false) -> void:
	canvas.draw_set_transform(at, -PI / 2.0 if fallen else 0.0, Vector2(facing, 1.0))
	Appearance.draw(canvas, Vector2(.61, .79), tint, 0.0, 0.0, 0.0, fallen)
	match weapon:
		Encounter.Weapon.BOW:
			canvas.draw_arc(Vector2(10, -1), 9.0, -1.32, 1.32, 20, tint, 1.35, true)
			canvas.draw_line(Vector2(12.2, -9.7), Vector2(12.2, 7.7), tint, .85, true)
		Encounter.Weapon.STAFF:
			canvas.draw_line(Vector2(8, 13), Vector2(14, -11), tint, 1.4, true)
			canvas.draw_polyline(PackedVector2Array([
				Vector2(14, -17), Vector2(17, -13), Vector2(14, -9), Vector2(11, -13), Vector2(14, -17),
			]), tint, 1.15, true)
		Encounter.Weapon.GREATSWORD:
			canvas.draw_line(Vector2(6, 5), Vector2(11, 9), tint, 1.2, true)
			canvas.draw_polyline(PackedVector2Array([
				Vector2(9, 6), Vector2(18, -7), Vector2(23, -9), Vector2(22, -4), Vector2(12, 8),
			]), tint, 1.2, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func triss(canvas: CanvasItem, at: Vector2, facing: float, stride: float, light: float, motion: TrissMotion) -> void:
	canvas.draw_set_transform(at + Vector2(0, 16), 0.0, Vector2(1.0, .26))
	canvas.draw_circle(Vector2.ZERO, 10.0, Color(Color.BLACK, .64), true, -1.0, true)
	canvas.draw_set_transform(at, 0.0, Vector2(facing, 1.0))
	var cloth_edge := Color("#aaa6a3").lightened(.18 * light)
	var skin := Color("#bea398").lightened(.13 * light)
	var hair := Color("#854346")
	var hair_edge := Color("#a25a56").lerp(Color("#ca8476"), .62 * light)

	# 兩腳錯開時只抬起向前跨的那一側，腰線以下仍貼著地面。
	var step_amount := absf(stride)
	var far_foot := Vector2(2.5 * stride, -1.55 * maxf(stride, 0.0))
	var near_foot := Vector2(-2.5 * stride, 1.55 * minf(stride, 0.0))
	_ink_shape(canvas, PackedVector2Array([
		Vector2(-.8, 7), Vector2(4.5, 7), Vector2(4.8, 13) + far_foot * .6,
		Vector2(7, 15.6) + far_foot, Vector2(6.3, 16.8) + far_foot,
		Vector2(1.6, 16.8) + far_foot, Vector2(.2, 11.4) + far_foot * .3,
	]), Color("#2e2c2b"), Color("#777370"), 1.0)
	_ink_shape(canvas, PackedVector2Array([
		Vector2(-5, 7), Vector2(-.8, 7), Vector2(-1.9, 11.4) + near_foot * .3,
		Vector2(-2.8, 16.7) + near_foot, Vector2(-7.4, 16.7) + near_foot,
		Vector2(-7.7, 15.3) + near_foot, Vector2(-5.4, 13.9) + near_foot * .6,
	]), Color("#2e2c2b"), Color("#777370"), 1.0)
	# 遠側上臂在身後，前臂可以橫到衣服前方。走動時雙臂反向擺動。
	var lean := (.059 * step_amount + deg_to_rad(motion.posture.x)) * facing
	var body := at + Vector2(lean * 8.0, 0)
	var flip := Vector2(facing, 1.0)
	canvas.draw_set_transform(body, lean, flip)
	var cloth := Color("#827e7b").lightened(.11 * light)
	var arms := motion.arms + Vector4(-17, -12, 17, 12) * stride
	var far_elbow := _sleeve(canvas, Vector2(5.0, -4.6), arms.z, cloth.darkened(.14), cloth_edge)
	_ink_shape(canvas, PackedVector2Array([
		Vector2(-5.9, -7), Vector2(-2.3, -8.8), Vector2(4.4, -8), Vector2(6.2, -5.9),
		Vector2(5.6, 3.6), Vector2(6.1, 8.2), Vector2(2.5, 9.4), Vector2(-3.3, 9.1),
		Vector2(-6.6, 8.2), Vector2(-5.9, 3.7),
	]), cloth, cloth_edge, 1.05)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(-4.9, -5.8), Vector2(-.1, -4), Vector2(1.9, -2.5), Vector2(5.4, -5.7),
	]), Color("#c4c1bd"), 1.2, true)
	canvas.draw_line(Vector2(2, -2.4), Vector2(.8, 8.2), Color("#55514e"), 1.0, true)
	_forearm(canvas, far_elbow, arms.w, skin.darkened(.08), motion.expression, false)
	var near_elbow := _sleeve(canvas, Vector2(-5.2, -4.6), arms.x, cloth, cloth_edge)

	# 以頸部為支點低頭，瀏海、五官與後髮保持對齊。
	var neck := Vector2(0, -7.8)
	var tilt := deg_to_rad(motion.posture.y) * facing
	var head := body + neck.rotated(lean) - neck.rotated(lean + tilt)
	canvas.draw_set_transform(head, lean + tilt, flip)
	var tips := Vector2(-1.0 * step_amount - .45 * stride, -.63 * step_amount)
	_ink_shape(canvas, PackedVector2Array([
		Vector2(-9, -15), Vector2(-6.2, -18.3), Vector2(-2.7, -20), Vector2(2.5, -19.7),
		Vector2(5.9, -18), Vector2(7.5, -15.1), Vector2(6.3, -11.4), Vector2(8, -7),
		Vector2(7.4, -4.8), Vector2(4.4, -3.7), Vector2(5.4, -6.3), Vector2(3.9, -8.2),
		Vector2(.6, -8), Vector2(-.9, -4.8), Vector2(-3.4, -2.7), Vector2(-3, -5.4),
		Vector2(-6.1, -3.1) + tips * .5, Vector2(-10, -3.2) + tips,
		Vector2(-11.6, -5.4) + tips, Vector2(-8.8, -4.8) + tips * .65,
		Vector2(-10.3, -7.6), Vector2(-9.3, -10.7),
	]), Color("#663337"), hair_edge, .9)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-1.1, -10.4), Vector2(3.7, -10.1), Vector2(4.3, -6.6), Vector2(1.9, -5.6),
		Vector2(-.4, -7.4),
	]), Color("#98796f"))
	_ink_shape(canvas, PackedVector2Array([
		Vector2(-4.8, -14.7), Vector2(-1.7, -17.8), Vector2(3.3, -17.2), Vector2(5.6, -15.1),
		Vector2(6.1, -13.3), Vector2(7, -12.2), Vector2(5.8, -11.6), Vector2(5.3, -9.4),
		Vector2(3, -8.3), Vector2(.8, -8.8), Vector2(-2.7, -10.3), Vector2(-4.2, -12.2),
	]), skin, Color("#c9ada0"), .78)
	if motion.expression == "生氣":
		canvas.draw_line(Vector2(2.9, -14.0), Vector2(5.1, -12.7), Color("#663233"), 1.15, true)
	elif motion.expression == "開心":
		canvas.draw_polyline(PackedVector2Array([Vector2(3.0, -12.7), Vector2(4.2, -13.45),
			Vector2(5.1, -12.7)]), Color("#663233"), .95, true)
	else:
		canvas.draw_line(Vector2(3.5, -13.1), Vector2(4.9, -13.2), Color("#663233"), 1.15, true)
	_ink_shape(canvas, PackedVector2Array([
		Vector2(-8.9, -14.8), Vector2(-6.1, -18.2), Vector2(-2.6, -19.8), Vector2(2.4, -19.5),
		Vector2(5.4, -17.8), Vector2(6.8, -15.7), Vector2(6, -14.7), Vector2(4.7, -16),
		Vector2(3.1, -16.4), Vector2(1, -14.2), Vector2(-1.1, -13.4), Vector2(-3, -10.5),
		Vector2(-5.5, -9.9), Vector2(-4.8, -13.3), Vector2(-7.1, -12.2),
	]), hair, hair_edge, .8)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(-6.3, -15.2), Vector2(-3.5, -17.6), Vector2(.3, -18.1),
	]), Color("#b96e62").lightened(.18 * light), 1.2, true)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(-7.3, -10.3), Vector2(-8.2, -7.5) + tips * .25, Vector2(-7.2, -5.9) + tips * .6,
	]), hair, 1.25, true)
	canvas.draw_set_transform(body, lean, flip)
	_forearm(canvas, near_elbow, arms.y, skin, motion.expression, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _sleeve(canvas: CanvasItem, shoulder: Vector2, angle: float, cloth: Color, edge: Color) -> Vector2:
	var axis := Vector2.from_angle(deg_to_rad(angle))
	var elbow := shoulder + axis * 7.1
	var side := axis.orthogonal() * 1.95
	canvas.draw_line(shoulder, elbow, edge, 5.0, true)
	canvas.draw_circle(shoulder, 2.5, edge, true, -1.0, true)
	canvas.draw_line(shoulder, elbow, cloth, 3.7, true)
	canvas.draw_circle(shoulder, 1.9, cloth, true, -1.0, true)
	canvas.draw_line(elbow - side, elbow + side, edge, 1.55, true)
	return elbow


static func _forearm(canvas: CanvasItem, elbow: Vector2, angle: float, skin: Color, mood: String, near: bool) -> void:
	var axis := Vector2.from_angle(deg_to_rad(angle))
	var palm := elbow + axis * 6.7
	var path := PackedVector2Array([elbow, elbow + axis * 1.3, palm])
	canvas.draw_polyline(path, Color("#433633"), 3.25, true)
	canvas.draw_polyline(path, skin, 2.15, true)
	canvas.draw_circle(palm, 1.18, skin, true, -1.0, true)
	var fingers := axis * 1.55
	if near and mood == "驚慌":
		fingers = Vector2(2.45, .58)
	canvas.draw_line(palm, palm + fingers, skin, 1.45, true)


static func equipment_outline(canvas: CanvasItem, at: Vector2, ink: Color) -> void:
	var side := PackedVector2Array([
		Vector2(0, -139), Vector2(7, -138), Vector2(12, -134), Vector2(14, -127),
		Vector2(14, -119), Vector2(12, -112), Vector2(8, -107), Vector2(7, -102),
		Vector2(8, -97), Vector2(16, -93), Vector2(24, -91), Vector2(29, -86),
		Vector2(32, -77), Vector2(33, -60), Vector2(35, -41), Vector2(38, -20),
		Vector2(39, 6), Vector2(42, 16), Vector2(43, 25), Vector2(41, 31),
		Vector2(38, 30), Vector2(35, 22), Vector2(33, 9), Vector2(31, -12),
		Vector2(27, -34), Vector2(24, -51), Vector2(23, -63), Vector2(21, -48),
		Vector2(19, -32), Vector2(19, -21), Vector2(22, -9), Vector2(23, 6),
		Vector2(22, 23), Vector2(20, 44), Vector2(17, 66), Vector2(18, 82),
		Vector2(17, 103), Vector2(15, 123), Vector2(17, 131), Vector2(20, 136),
		Vector2(17, 139), Vector2(8, 139), Vector2(6, 136), Vector2(8, 124),
		Vector2(8, 105), Vector2(8, 84), Vector2(7, 66), Vector2(5, 43),
		Vector2(3, 23), Vector2(2, 12), Vector2(0, 8),
	])
	var points := side.duplicate()
	for index in range(side.size() - 2, 0, -1):
		points.append(Vector2(-side[index].x, side[index].y))
	canvas.draw_set_transform(at)
	_ink_shape(canvas, _rounded_outline(points), Color("#25221f"), ink, 1.35)
	canvas.draw_set_transform(Vector2.ZERO)


static func wolf(canvas: CanvasItem, at: Vector2, facing: float, selection: int, tint: Color) -> void:
	canvas.draw_set_transform(at, 0.0, Vector2(facing, 1.0))
	var outline := PackedVector2Array([
		Vector2(-24, 3), Vector2(-28, -2), Vector2(-21, -1), Vector2(-15, -5), Vector2(-7, -7),
		Vector2(3, -6), Vector2(8, -5), Vector2(13, -8), Vector2(15, -12), Vector2(18, -7),
		Vector2(19, -9), Vector2(21, -5), Vector2(27, -2), Vector2(26, 1), Vector2(20, 2),
		Vector2(15, 6), Vector2(9, 8), Vector2(-1, 9), Vector2(-11, 7), Vector2(-16, 3),
	])
	canvas.draw_colored_polygon(outline, Color("#0b0b0b"))
	outline.append(outline[0])
	canvas.draw_polyline(outline, tint, 1.35, true)
	var leg := PackedVector2Array([Vector2(9, 7), Vector2(5, 14), Vector2(0, 14)])
	var rear := PackedVector2Array([Vector2(-13, 6), Vector2(-15, 12), Vector2(-19, 13)])
	canvas.draw_polyline(leg, Color.WHITE if selection == Encounter.Parts.LEGS else tint,
		3.0 if selection == Encounter.Parts.LEGS else 1.3, true)
	canvas.draw_polyline(rear, tint, 1.2, true)
	canvas.draw_circle(Vector2(19, -3), 1.05, tint, true, -1.0, true)
	match selection:
		Encounter.Parts.HEAD:
			canvas.draw_polyline(PackedVector2Array([
				Vector2(10, -6), Vector2(15, -12), Vector2(18, -7), Vector2(21, -5),
				Vector2(27, -2), Vector2(26, 1), Vector2(20, 2), Vector2(15, 6),
			]), Color.WHITE, 2.65, true)
		Encounter.Parts.BODY:
			canvas.draw_polyline(PackedVector2Array([
				Vector2(-15, -5), Vector2(-7, -7), Vector2(3, -6), Vector2(8, -5),
			]), Color.WHITE, 2.65, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func weapon_icon(icon: CanvasItem, weapon: int, center: Vector2, icon_scale: float,
		ink: Color, wood: Color, light: Color) -> void:
	var scale := Vector2.ONE * icon_scale
	match weapon:
		Encounter.Weapon.GREATSWORD:
			icon.draw_set_transform(center, .47, scale)
			_draw_engraved_sword(icon, ink, wood, light)
		Encounter.Weapon.BOW:
			icon.draw_set_transform(center, -.15, scale)
			_draw_engraved_bow(icon, ink, wood, light)
		Encounter.Weapon.STAFF:
			icon.draw_set_transform(center, .38, scale)
			_draw_engraved_staff(icon, ink, wood, light)
	icon.draw_set_transform(Vector2.ZERO)


static func _draw_engraved_sword(icon: CanvasItem, ink: Color, wood: Color, light: Color) -> void:
	var blade := PackedVector2Array([
		Vector2(-12, 30), Vector2(-12, -44), Vector2(-1, -63), Vector2(10, -45), Vector2(12, 30),
	])
	_ink_shape(icon, blade, light, ink)
	icon.draw_colored_polygon(PackedVector2Array([
		Vector2(-1, -63), Vector2(-1, 30), Vector2(12, 30), Vector2(10, -45),
	]), wood)
	icon.draw_line(Vector2(-1, -58), Vector2(-1, 29), ink, 1.2, true)
	for h in range(-22, 24, 6):
		icon.draw_line(Vector2(2, h), Vector2(9, h - 9), ink, .75, true)
	_ink_shape(icon, PackedVector2Array([
		Vector2(-22, 25), Vector2(-12, 30), Vector2(12, 30), Vector2(22, 25),
		Vector2(23, 31), Vector2(13, 37), Vector2(-13, 37), Vector2(-23, 32),
	]), wood, ink)
	_ink_shape(icon, PackedVector2Array([
		Vector2(-5, 36), Vector2(5, 36), Vector2(4, 56), Vector2(7, 61),
		Vector2(3, 66), Vector2(-4, 65), Vector2(-7, 61), Vector2(-4, 56),
	]), wood, ink)
	for h in range(40, 56, 4):
		icon.draw_line(Vector2(-4, h + 2), Vector2(4, h - 1), light, 1.15, true)


static func _draw_engraved_bow(icon: CanvasItem, ink: Color, wood: Color, light: Color) -> void:
	var limbs := PackedVector2Array([
		Vector2(-30, -57), Vector2(-14, -54), Vector2(4, -42), Vector2(17, -24), Vector2(21, -8),
		Vector2(20, 10), Vector2(15, 25), Vector2(3, 43), Vector2(-13, 54), Vector2(-29, 57),
		Vector2(-25, 50), Vector2(-12, 47), Vector2(0, 36), Vector2(10, 22), Vector2(13, 9),
		Vector2(14, -8), Vector2(9, -23), Vector2(0, -36), Vector2(-14, -48), Vector2(-26, -50),
	])
	_ink_shape(icon, limbs, wood, ink)
	icon.draw_polyline(PackedVector2Array([
		Vector2(-25, -53), Vector2(-10, -48), Vector2(7, -34), Vector2(14, -21), Vector2(17, -9),
		Vector2(16, 12), Vector2(10, 27), Vector2(-2, 44), Vector2(-23, 53),
	]), light, 1.1, true)
	icon.draw_polyline(PackedVector2Array([Vector2(-26, -54), Vector2(-28, 1), Vector2(-25, 53)]), ink, .9, true)
	for h in range(-8, 10, 4):
		icon.draw_line(Vector2(14, h + 1), Vector2(20, h), ink, 1.15, true)
	icon.draw_line(Vector2(-38, 0), Vector2(36, 1), ink, 1.3, true)
	_ink_shape(icon, PackedVector2Array([
		Vector2(30, -5), Vector2(42, 1), Vector2(30, 6), Vector2(32, 1),
	]), wood, ink)
	icon.draw_line(Vector2(-37, -4), Vector2(-29, 0), wood, 2, true)
	icon.draw_line(Vector2(-38, 4), Vector2(-29, 0), wood, 2, true)


static func _draw_engraved_staff(icon: CanvasItem, ink: Color, wood: Color, light: Color) -> void:
	_ink_shape(icon, PackedVector2Array([
		Vector2(-4, 64), Vector2(-5, 37), Vector2(-2, 13), Vector2(-5, -10), Vector2(-8, -31),
		Vector2(-14, -43), Vector2(-12, -50), Vector2(-1, -43), Vector2(4, -25), Vector2(8, -46),
		Vector2(18, -55), Vector2(23, -50), Vector2(18, -41), Vector2(11, -28), Vector2(6, -11),
		Vector2(6, 14), Vector2(3, 39), Vector2(2, 62),
	]), wood, ink)
	icon.draw_polyline(PackedVector2Array([
		Vector2(-2, 60), Vector2(-1, 34), Vector2(2, 11), Vector2(0, -12), Vector2(-2, -25),
	]), light, 1.4, true)
	for h in range(-14, 11, 4):
		icon.draw_line(Vector2(-4, h + 3), Vector2(6, h), ink, 1.3, true)
	_ink_shape(icon, PackedVector2Array([
		Vector2(1, -58), Vector2(9, -51), Vector2(8, -41), Vector2(3, -35), Vector2(-5, -43), Vector2(-6, -51),
	]), light, ink)
	icon.draw_polyline(PackedVector2Array([Vector2(1, -58), Vector2(2, -47), Vector2(3, -35)]), ink, 1, true)


static func _ink_shape(icon: CanvasItem, points: PackedVector2Array, fill: Color, ink: Color, width := 1.4) -> void:
	icon.draw_colored_polygon(points, fill)
	points.append(points[0])
	icon.draw_polyline(points, ink, width, true)


static func _rounded_outline(points: PackedVector2Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 2.0
	var count := points.size()
	for index in range(count + 1):
		var previous := points[posmod(index - 1, count)]
		var following := points[(index + 1) % count]
		var handle := (following - previous) * .12
		curve.add_point(points[index % count], -handle, handle)
	var outline := curve.get_baked_points()
	outline.remove_at(outline.size() - 1)
	return outline
