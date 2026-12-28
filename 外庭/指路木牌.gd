@tool
extends "res://外庭/庭院物件.gd"


enum Crossing { HILL, WELL, BRIDGE }
@export var crossing := Crossing.HILL


func _draw() -> void:
	# 以木板下端為原點。木橋以橋拱指路，提籃與雜貨店的招牌呼應。
	# 逐行對齊地面格距，柱腳稍寬，影尖在草邊收掉。
	for row in range(36):
		var left := row * 2 - 7 + (1 if row % 7 < 2 else 0)
		var width := 14 - (row >> 3) - maxi(0, row - 32) * 2
		draw_rect(Rect2(left, -row, width, 1), Color("28251e59"))
	draw_rect(Rect2(-8,-98,16,98),Color("2d2721"))
	draw_rect(Rect2(-6,-100,11,98),Color("674e38"))
	draw_rect(Rect2(-6,-98,3,91),Color("a68a5e"))
	draw_rect(Rect2(-6,-101,11,4),Color("c4aa7d"))
	draw_line(Vector2(0,-28),Vector2(1,-4),Color("443528"),2)
	for i in 2:
		draw_set_transform(Vector2(-2 if i==0 else 6,-78+i*32),-.045 if i==0 else .037)
		var plank := PackedVector2Array([Vector2(-39,-12),Vector2(36,-12),Vector2(39,-9),Vector2(37,7),Vector2(34,12),Vector2(-18,12),Vector2(-20,10),Vector2(-39,11)])
		draw_colored_polygon(plank,Color("77634d") if i==0 else Color("664d38"))
		for j in 6:
			var left := float((j*19+i*9)%44-33)
			draw_line(Vector2(left,-7+3*j),Vector2(left+16+j*1.4,-8+3*j),Color("47311f72"),1.0)
		draw_line(Vector2(-38,4),Vector2(-27,3), Color("3c3025"),1.6)
		draw_polyline(PackedVector2Array(plank)+PackedVector2Array([plank[0]]),Color("30291f"),2.5)
		draw_line(Vector2(-38,-10),Vector2(35,-10),Color("d1b684"),2)
		draw_line(Vector2(-37,8),Vector2(34,9),Color("503825"),2)
		for n in [-1,1]:
			draw_circle(Vector2(n*31,-1),1.9,Color("342e28"))
			draw_circle(Vector2(n*31,-2),.8,Color("d3b481"))
		var paint := Color("e2d3b5")
		var way := -1 if i==0 else 1
		if i == 0 and crossing != Crossing.HILL:
			draw_line(Vector2(6,0),Vector2(22,0),paint,2.5)
			draw_polyline([Vector2(15,-6),Vector2(22,0),Vector2(15,6)],paint,2.5)
		elif crossing == Crossing.WELL and i == 1:
			draw_line(Vector2(19,-6),Vector2(9,5),paint,2.6)
			draw_polyline([Vector2(9,-3),Vector2(9,5),Vector2(17,5)],paint,2.6)
		else:
			draw_line(Vector2(14,way*-7),Vector2(14,way*6),paint,2.4)
			draw_polyline([Vector2(8,0),Vector2(14,way*6),Vector2(20,0)],paint,2.4)
		if i == 0 and crossing != Crossing.HILL:
			draw_polyline([Vector2(-25,5),Vector2(-20,-2),Vector2(-9,-2),Vector2(-4,5)],paint,3)
			draw_line(Vector2(-24,-6),Vector2(-5,-6),paint,1.7)
			for x in [-22,-7]:
				draw_line(Vector2(x,-7),Vector2(x,1),paint,2)
		elif i == 1 and crossing == Crossing.BRIDGE:
			draw_polyline([Vector2(-20,-1),Vector2(-17,-6),Vector2(-12,-6),Vector2(-9,-1)],paint,2)
			draw_colored_polygon([Vector2(-24,-1),Vector2(-5,-1),Vector2(-9,6),Vector2(-20,6)],paint)
			draw_line(Vector2(-21,2),Vector2(-8,2),Color("735943"),1)
		elif i==0:
			draw_polyline([Vector2(-22,0),Vector2(-13,-7),Vector2(-4,0)],paint,2.4)
			draw_rect(Rect2(-19,0,12,6),paint)
			draw_rect(Rect2(-14,2,3,4),Color("644a33"))
		else:
			draw_colored_polygon([Vector2(-25,-6),Vector2(-4,-6),Vector2(-5,-2),Vector2(-10,0),Vector2(-10,3),Vector2(-5,6),Vector2(-20,6),Vector2(-15,3),Vector2(-15,0),Vector2(-20,-1)],paint)
	draw_set_transform(Vector2.ZERO)
	for i in 9:
		draw_line(Vector2(i*3-12,1),Vector2(i*4-15,-6-(i*7)%11),Color("8c8955"),2)
