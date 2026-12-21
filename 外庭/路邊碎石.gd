@tool
extends Node2D

const Batch = preload("res://外庭/碎石網格.gd")
@export var count := 355
var _mesh: ArrayMesh
var _points := PackedVector2Array()
var _width := 0.0
var _count := 0

# 跟著道路的控制點放置石子與車轍外緣的小草，更新只在變更曲線時進行。
func _ready() -> void:
	get_parent().draw.connect(queue_redraw)


func _draw() -> void:
	var trail := get_parent() as Line2D
	if not trail or trail.points.size() < 2:
		return
	if _mesh == null or trail.points != _points or trail.width != _width or count != _count:
		_points = trail.points
		_width = trail.width
		_count = count
		_mesh = _make_mesh(trail)
	draw_mesh(_mesh,null)


func _make_mesh(trail: Line2D) -> ArrayMesh:
	var batch := Batch.new()
	var line := Curve2D.new()
	for pt in trail.points:
		line.add_point(pt)
	var random := RandomNumberGenerator.new()
	random.seed = 82764 if count == 355 else 82764 + count
	for i in count:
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
		batch.basis = Transform2D(random.randf_range(-.48,.48),Vector2(size,size*.66),0,pos)
		batch.polygon([Vector2(-1,.16),Vector2(-.54,-.55),Vector2(.68,-.6),Vector2(1.55,.1),Vector2(1,.86),Vector2(-.66,1)],Color("31291e75"))
		batch.polygon([Vector2(-1,0),Vector2(-.54,-.8),Vector2(.45,-1),Vector2(1,0),Vector2(.85,.53),Vector2(-.81,.59)],shade)
		batch.stroke(Vector2(-.75,-.48),Vector2(.26,-.78),shade.lightened(.21),.31)
	# 石縫旁的短草以小簇分布，保留大段踩實的裸土。
	for i in int(line.get_baked_length()/89.):
		var basis := line.sample_baked_with_rotation(random.randf()*line.get_baked_length())
		var edge: Vector2 = basis.origin + basis.y*trail.width*random.randf_range(.30,.43)*(1. if random.randf() < .5 else -1.)
		if edge.y < 1015: continue
		batch.basis = Transform2D.IDENTITY
		for tuft in random.randi_range(2,5):
			var p := edge + basis.x*random.randf_range(-29,29)+basis.y*random.randf_range(-6,6)
			batch.polygon([p+Vector2(-8,0),p+Vector2(0,-3),p+Vector2(11,-1),p+Vector2(3,2)],Color("322e2445"))
			for leaf in random.randi_range(4,9):
				var base := p + Vector2(random.randf_range(-5,5),0)
				var tip := base + Vector2(random.randf_range(-5,6),random.randf_range(-10,-3))
				batch.polygon([base,base+Vector2(1.9,0),tip], Color("666140").lerp(Color("bbb07a"),random.randf()))
	return batch.build()
