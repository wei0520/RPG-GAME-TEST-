@tool
extends "res://外庭/庭院物件.gd"

# 基準點為木橋中心。水面、岸石和通行邊界共用同一條溪流曲線。
const Batch = preload("res://外庭/碎石網格.gd")
var _stone_mesh: ArrayMesh
var _grain_mesh: ArrayMesh
var _highlights: ArrayMesh
var _clumps: Array[Transform2D] = []
var _regions: Array[Rect2] = []
var _tints: Array[Color] = []
const GRASS := preload("res://素材/村莊/岩坡草木.png")
const ROCKS := preload("res://素材/村莊/地表/溪石.png")
const BED := preload("res://素材/村莊/河床碎石.jpg")
const BRIDGE_HALF := 175.0
const RAIL := 61.0
const START := -1600
const END := 2304


func _center(y: float) -> float:
	return (109*sin(y*.0041) + 32*sin(y*.0092)) * (.35 + .65*smoothstep(75,355,absf(y)))


func _bank(y: float) -> float:
	return 115.0 + 14*sin(y*.017) + 9*sin(y*.033)


func _ready() -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in range(START,END+1,16):
		var center := _center(y)
		var span := _bank(y)*1.42
		var i := vertices.size()
		vertices.append(Vector2(center-span,y))
		vertices.append(Vector2(center+span,y))
		uv.append(Vector2(0,y))
		uv.append(Vector2(1,y))
		if y != START:
			indices.append_array([i-2,i-1,i, i,i-1,i+1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	$"水面".mesh = mesh
	_build_banks()
	queue_redraw()


func add_barriers(paths, unit: float, parent_space := Transform2D.IDENTITY) -> void:
	# 由上下兩側往橋面收口，避免在兩段河岸之間留下可穿越的縫隙。
	var basis := parent_space * transform
	for dir: int in [-1,1]:
		var depth := RAIL
		var stop := 880.0 if dir < 0 else float(END)
		while depth < stop:
			# 沿彎岸縮短取樣段，避免轉彎處的矩形伸入岸上小徑。
			var next := minf(depth+36, stop)
			var low := INF
			var high := -INF
			for h in 5:
				var y := lerpf(depth,next,h*.25)*dir
				low = minf(low,_center(y)-_bank(y))
				high = maxf(high,_center(y)+_bank(y))
			# 橋的另一端僅開放林道，岸外的深山尚無通行區。
			if (dir > 0 and depth >= 493) or (dir < 0 and depth >= 421):
				high = 1000.0
			var shape := Rect2(low,depth if dir>0 else -next,high-low,next-depth)
			var box := basis*shape
			paths._block(Rect2(box.position*unit,box.size*unit))
			depth = next
		var rail := basis*Rect2(-BRIDGE_HALF,dir*RAIL-5,BRIDGE_HALF*2,10)
		paths._block(Rect2(rail.position*unit,rail.size*unit))


func _draw() -> void:
	if not _stone_mesh:
		return
	draw_mesh(_stone_mesh,null)
	draw_mesh(_grain_mesh,BED)
	draw_mesh(_highlights,null)
	for i in _clumps.size():
		draw_set_transform_matrix(_clumps[i])
		var rect := _regions[i]
		if rect.size.x == 112:
			draw_texture_rect_region(ROCKS, Rect2(-56,-61,112,78), rect, _tints[i])
		else:
			draw_texture_rect_region(GRASS,Rect2(-384,-406,768,rect.size.y),rect,_tints[i])
	draw_set_transform(Vector2.ZERO)


func _build_banks() -> void:
	var stone := Batch.new()
	var grain := Batch.new()
	var edge := Batch.new()
	_clumps.clear()
	_regions.clear()
	_tints.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 36980
	for side: int in [-1,1]:
		var y := float(START)
		while y < END:
			y += rng.randf_range(16,67)
			if absf(y) < 98:
				continue
			var shore := _center(y)+_bank(y)*side
			# 潮濕的石灘沿水線延伸，不規則地夾幾叢蘆草與露出水面的大石。
			for n in rng.randi_range(2,7):
				var shift := rng.randf_range(-28,27)
				var p := Vector2(shore + rng.randf_range(-24,15)*side, y + shift)
				_stone(stone,grain,edge,rng,p,rng.randf_range(3,11))
			if rng.randf() < .31:
				var p := Vector2(shore + rng.randf_range(-61,-22)*side,y)
				_stone(stone,grain,edge,rng,p,rng.randf_range(10,22))
			if rng.randf() < .53:
				continue
			var grass := rng.randf() < .67
			var rect := Rect2(768,512,768,512) if grass else Rect2(posmod(hash(y),3)*112,0,112,78)
			var tint := rng.randf_range(.7,.96)
			var s := rng.randf_range(.12,.24)
			var x := shore + side*rng.randf_range(14,47)
			var tilt := rng.randf_range(-.11,.11)
			var factor := Vector2(s*side,s) if grass else Vector2(side,1)
			_clumps.append(Transform2D(tilt if grass else 0.,factor,0,Vector2(x,y).round()))
			_regions.append(rect)
			_tints.append(Color(tint,tint,tint))
	_stone_mesh = stone.build()
	_grain_mesh = grain.build()
	_highlights = edge.build()


func _stone(stone: Batch, grain: Batch, edge: Batch, rng: RandomNumberGenerator, p: Vector2, size: float) -> void:
	var variation := rng.randf_range(-.18,.18)
	var face := PackedVector2Array([Vector2(-1,.19),Vector2(-.76,-.49),Vector2(variation,-.83),
			Vector2(.62,-.54+variation),Vector2(1,.16),Vector2(.52,.6),Vector2(-.62,.48)])
	var color := Color("4b4c43").lerp(Color("948b72"),rng.randf())
	stone.basis = Transform2D(variation,Vector2(size,size*rng.randf_range(.65,1.0)),0,p)
	grain.basis = stone.basis
	edge.basis = stone.basis
	stone.polygon(Transform2D(.0,Vector2(.21,.41))*face,Color("19262790"))
	stone.polygon(face,color.darkened(.3))
	stone.polygon([face[0],face[1],face[2],face[3],Vector2(.32,.04),Vector2(-.23,.21)],color)
	if size >= 6:
		var uv := PackedVector2Array()
		var base := Vector2(.5+sin(p.y)*.33,.5+cos(p.x)*.33)
		for point in face:
			uv.append(base+point*size/210.)
		grain.polygon(face,Color(1.12,1.13,1.15,.38),uv)
	edge.stroke(face[1],face[2],color.lightened(.23),.11)
	if size > 9:
		edge.stroke(Vector2(-1.18,.39),Vector2(-.39,.58),Color("d2d9cdae"),.09)
		edge.stroke(Vector2(.16,.77),Vector2(1.13,.51),Color("d2d9cd78"),.075)
