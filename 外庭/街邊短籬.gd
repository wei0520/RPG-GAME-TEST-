@tool
extends "res://外庭/庭院物件.gd"


func _draw() -> void:
	var posts := [Vector2(-125,0), Vector2(-45,3), Vector2(39,1), Vector2(124,-2)]
	draw_colored_polygon([Vector2(-123,0),Vector2(128,1),Vector2(168,-20),Vector2(-93,-16)],Color("24231e46"))
	for j in 3:
		for h in [17,34]:
			var a: Vector2 = posts[j] - Vector2(0,h)
			var b: Vector2 = posts[j+1] - Vector2(0,h-1)
			draw_line(a,b,Color("3f352a"),10)
			draw_line(a,b,Color("786549"),7)
			draw_line(a-Vector2(0,3),b-Vector2(0,3),Color("ae986e"),1.6)
			draw_line(a+Vector2(13,1),b-Vector2(29,1),Color("594732"),1)
	for i in posts.size():
		var p: Vector2 = posts[i]
		draw_set_transform(p, sin(i*11.6)*.087)
		draw_rect(Rect2(-7,-48,14,50),Color("3d362c"))
		draw_rect(Rect2(-6,-46,9,45),Color("78664e"))
		draw_rect(Rect2(-6,-45,2,38),Color("a8926d"))
		draw_rect(Rect2(-6,-49,12,4),Color("b39f7e"))
		for y in [-33,-17]:
			draw_rect(Rect2(-2,y,3,3),Color("38302a"))
	draw_set_transform(Vector2.ZERO)
