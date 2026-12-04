extends RefCounted

const Encounter = preload("res://戰鬥與讀條.gd")
const UNARMED := -1


static func traveler(canvas: CanvasItem, at: Vector2, weapon: int, tint: Color, facing := 1.0, fallen := false) -> void:
	canvas.draw_set_transform(at, -PI / 2.0 if fallen else 0.0, Vector2(facing, 1.0))
	var cape := PackedVector2Array([
		Vector2(-6, -7), Vector2(1, -7), Vector2(6, 0), Vector2(6, 10), Vector2(2, 8),
		Vector2(-2, 11), Vector2(-6, 9), Vector2(-13, 10), Vector2(-9, 4),
	])
	canvas.draw_colored_polygon(cape, Color(Color("#0b0b0b"), tint.a))
	cape.append(cape[0])
	canvas.draw_polyline(cape, tint, 1.25, true)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(-5, -7), Vector2(-5, -12), Vector2(-1, -16), Vector2(3, -15),
		Vector2(6, -11), Vector2(2, -6), Vector2(-2, -6), Vector2(-5, -7),
	]), tint, 1.25, true)
	canvas.draw_line(Vector2(-2, 7), Vector2(-6, 10), Color(tint, tint.a * .55), 1.0, true)
	canvas.draw_polyline(PackedVector2Array([Vector2(3, -4), Vector2(6, 0), Vector2(10, -1)]), tint, 1.2, true)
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
	_armory_ink_shape(icon, blade, light, ink)
	icon.draw_colored_polygon(PackedVector2Array([
		Vector2(-1, -63), Vector2(-1, 30), Vector2(12, 30), Vector2(10, -45),
	]), wood)
	icon.draw_line(Vector2(-1, -58), Vector2(-1, 29), ink, 1.2, true)
	for h in range(-22, 24, 6):
		icon.draw_line(Vector2(2, h), Vector2(9, h - 9), ink, .75, true)
	_armory_ink_shape(icon, PackedVector2Array([
		Vector2(-22, 25), Vector2(-12, 30), Vector2(12, 30), Vector2(22, 25),
		Vector2(23, 31), Vector2(13, 37), Vector2(-13, 37), Vector2(-23, 32),
	]), wood, ink)
	_armory_ink_shape(icon, PackedVector2Array([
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
	_armory_ink_shape(icon, limbs, wood, ink)
	icon.draw_polyline(PackedVector2Array([
		Vector2(-25, -53), Vector2(-10, -48), Vector2(7, -34), Vector2(14, -21), Vector2(17, -9),
		Vector2(16, 12), Vector2(10, 27), Vector2(-2, 44), Vector2(-23, 53),
	]), light, 1.1, true)
	icon.draw_polyline(PackedVector2Array([Vector2(-26, -54), Vector2(-28, 1), Vector2(-25, 53)]), ink, .9, true)
	for h in range(-8, 10, 4):
		icon.draw_line(Vector2(14, h + 1), Vector2(20, h), ink, 1.15, true)
	icon.draw_line(Vector2(-38, 0), Vector2(36, 1), ink, 1.3, true)
	_armory_ink_shape(icon, PackedVector2Array([
		Vector2(30, -5), Vector2(42, 1), Vector2(30, 6), Vector2(32, 1),
	]), wood, ink)
	icon.draw_line(Vector2(-37, -4), Vector2(-29, 0), wood, 2, true)
	icon.draw_line(Vector2(-38, 4), Vector2(-29, 0), wood, 2, true)


static func _draw_engraved_staff(icon: CanvasItem, ink: Color, wood: Color, light: Color) -> void:
	_armory_ink_shape(icon, PackedVector2Array([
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
	_armory_ink_shape(icon, PackedVector2Array([
		Vector2(1, -58), Vector2(9, -51), Vector2(8, -41), Vector2(3, -35), Vector2(-5, -43), Vector2(-6, -51),
	]), light, ink)
	icon.draw_polyline(PackedVector2Array([Vector2(1, -58), Vector2(2, -47), Vector2(3, -35)]), ink, 1, true)


static func _armory_ink_shape(icon: CanvasItem, points: PackedVector2Array, fill: Color, ink: Color) -> void:
	icon.draw_colored_polygon(points, fill)
	points.append(points[0])
	icon.draw_polyline(points, ink, 1.4, true)
