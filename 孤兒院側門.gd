extends "res://孤兒院木門.gd"

# 門面朝向畫面，通道仍沿左右方向。以門檻中心為基準。
const FACE := Rect2(-29, -44, 38, 66)



func _init(opening: Rect2, mirrored := false, sealed := false) -> void:
	super(opening, true, false, sealed)
	if mirrored:
		scale.x = -1.0


func face_hit(point: Vector2) -> bool:
	return FACE.has_point(transform.affine_inverse() * point)


# 走廊側的立柱與隔牆右緣共線，室內側的牆線沿斜角接入門框。
const WALL_INK := Color("494949")
const POST_X := -19.0
const HINGE := Vector2(-18, -38)


func _draw() -> void:
	var swing := smoothstep(0.0, 1.0, amount)
	var wall := Color("0a0a0a")
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-53), Vector2(8,-53),
		Vector2(8,-24), Vector2(-21,-24), Vector2(-21,-41)]), wall)
	draw_colored_polygon(PackedVector2Array([Vector2(-21,17), Vector2(8,17),
		Vector2(8,32), Vector2(-8,32), Vector2(-21,21)]), wall)
	draw_polyline(PackedVector2Array([Vector2(-5,-54), Vector2(-5,-52),
		Vector2(POST_X,-40), Vector2(POST_X,-38)]), WALL_INK, 1.25, true)
	draw_polyline(PackedVector2Array([Vector2(POST_X,17), Vector2(POST_X,19),
		Vector2(-5,31), Vector2(-5,33)]), WALL_INK, 1.25, true)
	draw_line(Vector2(5,-54), Vector2(5,-39), WALL_INK, 1.25, true)
	draw_line(Vector2(5,17), Vector2(5,33), WALL_INK, 1.25, true)
	# 門打開時收淡立柱，讓橫向地板露出。
	for i in 4:
		var y := -24 + 10 * i
		draw_rect(Rect2(-20,y,28,10.5), Color("201f1e") if i % 2 == 0 else Color("1c1b1a"))
		draw_line(Vector2(-20,y), Vector2(8,y), Color("121212"))
		draw_line(Vector2(-16 + i,y + 2), Vector2(5 - i,y + 2), Color("2c2b2a"))
	draw_rect(Rect2(-18,-38,23,55), Color(0,0,0,.88 - swing * .82))
	draw_rect(Rect2(-21,17,29,3), SHADE)
	draw_line(Vector2(POST_X,18),Vector2(5,18), Color("66635e"))
	for x in [POST_X, 5.0]:
		var opacity := 1.0 - .84 * swing
		draw_rect(Rect2(x-1,-40,3,58), Color(SHADE, opacity))
		draw_line(Vector2(x,-40), Vector2(x,18), Color(WALL_INK, opacity), 1.25, true)
	draw_rect(Rect2(-20,-41,27,3), Color("353432"))
	draw_line(Vector2(POST_X,-40), Vector2(5,-40), Color("696863"))
	_draw_leaf(HINGE, 22.0, 55.0, swing)
