@tool
extends "res://外庭/庭院物件.gd"


@export_enum("雙橫木", "補強斜板", "短樁") var style := 0


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(position.x)*37 + roundi(position.y)*11
	var posts := [Vector2(-125,0), Vector2(-45,3), Vector2(39,1), Vector2(124,-2)]
	if style == 1:
		posts[1] = Vector2(-56, 2)
		posts[2] = Vector2(53, -1)
	elif style == 2:
		posts = [Vector2(-125,0),Vector2(-70,1),Vector2(-7,-1),Vector2(54,2),Vector2(124,-2)]
	for i in [1,2]:
		posts[i] += Vector2(rng.randf_range(-6,6),rng.randf_range(-2,2))
	draw_colored_polygon([Vector2(-123,0),Vector2(128,1),Vector2(168,-20),Vector2(-93,-16)],Color("24231e46"))
	for j in posts.size()-1:
		for h in [17,34]:
			if style == 2 and h == 17 and j % 2 == 0: continue
			var a: Vector2 = posts[j] - Vector2(0,h)
			var b: Vector2 = posts[j+1] - Vector2(0,h-1)
			if style == 1 and j == 1 and h == 17:
				b.y -= 17
				a.y += 5
			draw_line(a,b,Color("3f352a"),10)
			var grain := Color("715f49").lerp(Color("8c7b5f"),rng.randf())
			draw_line(a,b,grain,7)
			draw_line(a-Vector2(0,3),b-Vector2(0,3),Color("ae986e"),1.6)
			for chip in 3:
				var knot := a.lerp(b,rng.randf_range(.11,.64))+Vector2(0,rng.randf_range(-1.5,2))
				draw_line(knot,knot+Vector2(rng.randf_range(6,24),.6),Color("43372894"),1)
			draw_line(a+Vector2(1,0),a+Vector2(11,0),Color("2b221c64"),6)
	for i in posts.size():
		var p: Vector2 = posts[i]
		var tilt := rng.randf_range(-.053, .053)
		if style == 1 and i == 1: tilt = -.128
		var height := rng.randf_range(.92,1.05)
		if style == 2: height = 1.15 if i%2 == 0 else .9
		draw_set_transform(p,tilt,Vector2(1,height))
		draw_rect(Rect2(-7,-48,14,50),Color("3d362c"))
		draw_rect(Rect2(-6,-46,9,45),Color("78664e"))
		draw_rect(Rect2(-6,-45,2,38),Color("a8926d"))
		draw_line(Vector2(0,-44),Vector2(1,-21),Color("524432"),1.1)
		draw_rect(Rect2(-6,-11,9,10),Color("382f255e"))
		draw_rect(Rect2(-6,-49,12,4),Color("b39f7e"))
		for y in [-33,-17]:
			draw_rect(Rect2(-2,y,3,3),Color("38302a"))
	draw_set_transform(Vector2.ZERO)
	if style == 1:
		for x in [-21, -13, -6]:
			draw_rect(Rect2(x,-35,3,9),Color("463832"))
			draw_rect(Rect2(x,-35,2,7),Color("c2a779"))
		for x in [-103, 44, 61]:
			for blade in 7:
				var start := Vector2(x + rng.randi_range(-11, 8), rng.randi_range(-2, 2))
				var tip := start + Vector2(rng.randi_range(-7, 8), -rng.randi_range(6, 17))
				draw_line(start, tip, Color("4b5037"), 3.)
				draw_line(start, tip, Color("95945b"), 1.)
