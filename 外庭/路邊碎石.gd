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
	var trail := get_parent() as Line2D
	if not trail: return
	trail.draw.connect(queue_redraw)
	if trail.points.size() >= 2:
		trail.set_instance_shader_parameter("start_at", trail.points[0])
		trail.set_instance_shader_parameter("end_at", trail.points[-1])
	if trail.width_curve or trail.points.size() < 3: return
	# 不移動中心線。交叉口兩端保留原寬，沿路緩慢收放。
	var length := 0.
	for i in range(1,trail.points.size()):
		length += trail.points[i].distance_to(trail.points[i-1])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(trail.points[0].round())
	var bands := maxi(3,roundi(length/162.))
	var profile := Curve.new()
	profile.max_value = 1.15
	profile.add_point(Vector2(0,1))
	for i in range(1,bands):
		var ratio := (float(i)+rng.randf_range(-.22,.22))/bands
		var width := rng.randf_range(.79,.95) if i%2 else rng.randf_range(1.03,1.145)
		# 只收窄兩條主路的長直段。接近農田岔路、水井和爐前時接回原寬。
		if trail.width >= 200.:
			var along := ratio * length
			var stretch := smoothstep(620.,825.,along) * (1.-smoothstep(1280.,1550.,along))
			if trail.name == &"西南村道":
				stretch = maxf(stretch,smoothstep(260.,490.,along)*(1.-smoothstep(1030.,1290.,along)))
			width *= 1. - stretch * (.125 + .045*sin(along*.021))
		profile.add_point(Vector2(ratio,width))
	profile.add_point(Vector2(1,1))
	trail.width_curve = profile

# 留出常走的井圈、取貨處和農舍門口。
func _work_area(p: Vector2) -> bool:
	return p.distance_to(Vector2(810,2820)) < 181. or p.distance_to(Vector2(558,4630)) < 166. or p.distance_to(Vector2(-1490,1360)) < 135.

func _span(trail: Line2D, ratio: float) -> float:
	return trail.width * (trail.width_curve.sample_baked(ratio) if trail.width_curve else 1.)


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
	random.seed = hash(Vector3i(roundi(trail.points[0].x),roundi(trail.points[0].y),count))
	var cluster := 0.
	var flank := 1.
	for i in count:
		# 讓石屑聚在同一側的路肩，中央留出踩實的泥地。
		if i % 5 == 0:
			cluster = random.randf() * line.get_baked_length()
			flank = -1. if random.randf() < .5 else 1.
		var s := clampf(cluster + random.randf_range(-37.,37.),0.,line.get_baked_length())
		var basis := line.sample_baked_with_rotation(s)
		var side := flank if i%5 != 4 else -flank
		var offset := random.randf_range(.29,.49) if i%9 else random.randf_range(.095,.28)
		var pos := basis.origin + basis.y*_span(trail,s/line.get_baked_length())*offset*side
		var size := random.randf_range(1.4,4.5)
		if random.randf() < .062:
			size *= 1.9
		var shade := Color("8d806d").lerp(Color("bcac92"),random.randf())
		var bare := sin(s*.017 + side*1.7) + .57*cos(s*.037)
		if pos.y < 1015 or _work_area(pos) or random.randf() < .24 + .44 * smoothstep(.1,1.2,bare): continue
		batch.basis = Transform2D(random.randf_range(-.48,.48),Vector2(size,size*random.randf_range(.48,.83)),0,pos.round())
		batch.polygon([Vector2(-1,.16),Vector2(-.54,-.55),Vector2(.68,-.6),Vector2(1.55,.1),Vector2(1,.86),Vector2(-.66,1)],Color("31291e75"))
		batch.polygon([Vector2(-1,0),Vector2(-.54,-.8),Vector2(.45,-1),Vector2(1,0),Vector2(.85,.53),Vector2(-.81,.59)],shade)
		batch.stroke(Vector2(-.75,-.48),Vector2(.26,-.78),shade.lightened(.13),.31)
	# 石縫旁的短草以小簇分布，保留大段踩實的裸土。
	for i in int(line.get_baked_length()/82.):
		var ratio := random.randf()
		var basis := line.sample_baked_with_rotation(ratio*line.get_baked_length())
		var normal := basis.y * (1. if random.randf() < .5 else -1.)
		var edge := basis.origin + normal*_span(trail,ratio)*random.randf_range(.32,.438)
		if edge.y < 1015 or _work_area(edge): continue
		# 工棚路口留給石徑和草墊。右側留兩段走出來的空隙。
		if edge.x > 770. and edge.x < 987. and (absf(edge.y-4490.) < 78. or absf(edge.y-4725.) < 67.):
			continue
		batch.basis = Transform2D.IDENTITY
		var spread := random.randf_range(16.,56.)
		var encroach := random.randf_range(3.,12.) + (7. if edge.distance_to(Vector2(2480,3160)) < 540. else 0.)
		for tuft in random.randi_range(2,6):
			var along := random.randf_range(-spread,spread)
			var p := edge + basis.x*along + normal*(random.randf_range(-3.,8.)-encroach*(1.-absf(along)/spread))
			# 土肩往內長出不等深的草墊，尖端仍能看見泥土。
			var reach := normal * random.randf_range(4.,10.)
			var bank := basis.x * random.randf_range(6.,14.)
			batch.polygon([p-bank,p-reach,p+bank*.8,p+bank+normal*5.,p+normal*8.,p-bank*.85+normal*5.],Color("62633d69"))
			batch.polygon([p+Vector2(-8,0),p+Vector2(0,-3),p+Vector2(11,-1),p+Vector2(3,2)],Color("322e2445"))
			for leaf in random.randi_range(4,9):
				var base := p + Vector2(random.randf_range(-5,5),0)
				var tip := base + Vector2(random.randf_range(-5,6),random.randf_range(-16,-5)) - normal*random.randf_range(1.,6.)
				batch.polygon([base,base+Vector2(1.9,0),tip], Color("57553e").lerp(Color("a69b69"),random.randf()))
	return batch.build()
