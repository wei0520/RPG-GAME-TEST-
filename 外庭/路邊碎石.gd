@tool
extends Node2D

# 跟著道路的控制點放置石子與車轍外緣的小草，更新只在變更曲線時進行。
func _ready() -> void:
	get_parent().draw.connect(queue_redraw)


func _draw() -> void:
	var trail := get_parent() as Line2D
	if not trail or trail.points.size() < 2:
		return
	var line := Curve2D.new()
	for pt in trail.points:
		line.add_point(pt)
	var random := RandomNumberGenerator.new()
	random.seed = 82764
	for i in 355:
		var s := random.randf()*line.get_baked_length()
		var basis := line.sample_baked_with_rotation(s)
		var side := -1 if i%2==0 else 1
		var offset := random.randf_range(.23,.45) if i%5 else random.randf_range(.025,.24)
		var pos := basis.origin + basis.y*trail.width*offset*side
		var size := random.randf_range(1.4,4.5)
		if i%11==0:
			size *= 2.7
		var shade := Color("8d806d").lerp(Color("d1bfa3"),random.randf())
		if pos.y < 1015: continue
		draw_set_transform(pos, random.randf_range(-.48,.48), Vector2(size,size*.66))
		draw_colored_polygon([Vector2(-1,.16),Vector2(-.54,-.55),Vector2(.68,-.6),Vector2(1.55,.1),Vector2(1,.86),Vector2(-.66,1)],Color("31291e75"))
		draw_colored_polygon([Vector2(-1,0),Vector2(-.54,-.8),Vector2(.45,-1),Vector2(1,0),Vector2(.85,.53),Vector2(-.81,.59)],shade)
		draw_line(Vector2(-.75,-.48),Vector2(.26,-.78),shade.lightened(.21),.31)
	draw_set_transform(Vector2.ZERO)
