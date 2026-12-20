@tool
extends Node2D

const GRAIN := preload("res://素材/村莊/碎石泥地.jpg")

# 井邊踩實的兩圈石板，外圈留幾處裸土。
func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21549
	draw_set_transform(Vector2.ZERO,0,Vector2(1,.61))
	for row in 2:
		var n := 16 + row*7
		var step := TAU/n
		var seam := 0.
		for i in n:
			var next := (i+1)*step + (0. if i == n-1 else rng.randf_range(-.15,.15)*step)
			var a := seam + row*.08
			var b := next + row*.08 - .021
			seam = next
			if row == 1 and i in [1,2,6,7,10,11,12,16,19,22]:
				continue
			var r := 60+row*45+rng.randf_range(-2,2)
			var edge := r+rng.randf_range(35,42) if row == 0 else r+rng.randf_range(23,43)
			var face := PackedVector2Array([
				Vector2.from_angle(a+.04)*r, Vector2.from_angle(b-.03)*(r+1),
				Vector2.from_angle(b)*(r+7),Vector2.from_angle(b)*(edge-8),
				Vector2.from_angle(b-.05)*edge,Vector2.from_angle(a+.04)*(edge-2),
				Vector2.from_angle(a)*(edge-10), Vector2.from_angle(a)*(r+7)])
			var tone := Color("807569").lerp(Color("ada395"),rng.randf())
			draw_colored_polygon(Transform2D(0,Vector2(1,3))*face,Color("342d2566"))
			draw_colored_polygon(face,tone)
			var uv := PackedVector2Array()
			for v in face:
				uv.append(Vector2(.5,.5) + v/352.0)
			draw_colored_polygon(face,Color(1.14,1.22,1.35,.40),uv,GRAIN)
			draw_polyline(face,Color("574d4155"),1.5)
			for j in face.size():
				var p := face[j]
				var q := face[(j+1)%face.size()]
				if q.x-p.x > 4:
					draw_line(p,q,tone.lightened(.16),2.0)
			for j in 6:
				var pos := Vector2.from_angle(rng.randf_range(a+.06,b-.06))*rng.randf_range(r+7,edge-9)
				draw_circle(pos,rng.randf_range(.7,1.7),Color("463e3438"))
