extends RefCounted

const Encounter = preload("res://戰鬥與讀條.gd")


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
		_:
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
