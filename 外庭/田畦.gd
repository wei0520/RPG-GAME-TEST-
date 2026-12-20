@tool
extends "res://外庭/庭院物件.gd"

const Batch = preload("res://外庭/碎石網格.gd")
enum Crop { WHEAT, GREENS, BEANS }
@export var dirt: Texture2D
@export var soil_material: ShaderMaterial
@export var wind_material: ShaderMaterial
@export var crop: Crop
@export var field_seed := 74

# 每個田畦各有一塊泥土與一個作物網格，尺寸直接取自碰撞範圍。
func _ready() -> void:
	if footprints.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = field_seed
	var area := footprints[0]
	var soil := Sprite2D.new()
	soil.texture = dirt
	soil.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	soil.position = area.get_center()
	soil.scale = (area.size + Vector2(40,34)) / soil.texture.get_size()
	soil.material = soil_material
	soil.set_instance_shader_parameter("plot_size",area.size+Vector2(40,34))
	soil.set_instance_shader_parameter("plot_origin",position+area.position-Vector2(20,17))
	add_child(soil)
	var batch := Batch.new()
	var plants := MeshInstance2D.new()
	if crop == Crop.WHEAT:
		_grain(batch,area,rng)
		plants.material = wind_material
	else:
		_garden(batch,area,rng)
	plants.mesh = batch.build()
	add_child(plants)


func _grain(batch: Batch, area: Rect2, rng: RandomNumberGenerator) -> void:
	var gust := rng.randf_range(0,400)
	for y in range(5,int(area.size.y),9):
		for x in range(4,int(area.size.x),7):
			if rng.randf() < .055:
				continue
			var root := area.position + Vector2(x+rng.randf_range(-4,4),y+rng.randf_range(-3,3))
			var h := rng.randf_range(29,47) + 5*sin(.038*x+.06*y)
			var stem := root + Vector2(rng.randf_range(-9,8),-h)
			var tip := stem + Vector2(rng.randf_range(-3,5),-rng.randf_range(10,18))
			var shade := rng.randf()*.5+.18+.17*sin(x*.023+y*.055)+.10*sin(x*.047-y*.076)
			var straw := Color("73603b").lerp(Color("c6ad6d"),shade)
			var ear := Color("92744c").lerp(Color("d6be86"),shade)
			var base := Vector2(gust,0)
			var mid := Vector2(gust,.73)
			var end := Vector2(gust,1)
			batch.polygon([root-Vector2(3,0),root+Vector2(2,0),stem],straw.darkened(.25),[base,base,mid])
			batch.polygon([root,root+Vector2(2,0),stem+Vector2(1,0),stem],straw,[base,base,mid,mid])
			var side := root + Vector2(rng.randf_range(-17,17),-h*.84)
			batch.polygon([root,root.lerp(side,.62)+Vector2(2,0),side],straw,[base,base,mid])
			var node := stem.lerp(tip,.42)
			var half := mid.lerp(end,.42)
			batch.polygon([stem,node+Vector2(3,0),tip,node-Vector2(3,0)],ear,[mid,half,end,half])
			batch.polygon([stem,tip+Vector2(-1,-4),node-Vector2(2,0)],ear.lightened(.14),[mid,end,half])


# 泥塊與斷續的土埂先畫在植株底下，前後列之間留出鬆土的空隙。
func _garden(batch: Batch, area: Rect2, rng: RandomNumberGenerator) -> void:
	for i in int(area.get_area()/170.0):
		var q := area.position + Vector2(rng.randf()*area.size.x,rng.randf()*area.size.y)
		var size := rng.randf_range(.6,2.7)
		var ink := Color("d2b78872") if rng.randf()<.27 else Color("2d241957")
		batch.polygon([q-Vector2(size,0),q-Vector2(0,size*.7),q+Vector2(size*1.6,0),q+Vector2(0,size*.51)],ink)
	for i in 114:
		var side := i%4
		var p := area.position + Vector2(rng.randf()*area.size.x,rng.randf()*area.size.y)
		if side < 2:
			p.y = (area.position.y if side == 0 else area.end.y) + rng.randf_range(-13,3)
		else:
			p.x = (area.position.x if side == 2 else area.end.x) + rng.randf_range(-12,7)
		for blade in rng.randi_range(2,5):
			var tip := p + Vector2(rng.randf_range(-6,6),rng.randf_range(-9,-2))
			batch.polygon([p,p+Vector2(2,0),tip],Color("575c36").lerp(Color("a29a60"),rng.randf()))
	if crop == Crop.BEANS:
		_trellis(batch,area,rng)
	else:
		_cabbages(batch,area,rng)


func _shadow(batch: Batch, p: Vector2, size: Vector2) -> void:
	for layer in 2:
		var shade := PackedVector2Array()
		for j in 11:
			shade.append(p+Vector2.from_angle(j*TAU/11.)*size)
		batch.polygon(shade,Color("201c168a") if layer else Color("2a241942"))
		size *= .73


func _cabbages(batch: Batch, area: Rect2, rng: RandomNumberGenerator) -> void:
	for row in 5:
		var x := rng.randf_range(13,32)
		var y := area.position.y + 28 + row*46
		# 同畦有長成的菜心、較晚發芽的幼苗與少量缺株。
		while x < area.size.x-10:
			var curve := sin(x*.019+row*.9)
			var root := Vector2(area.position.x+x,y+curve*4+rng.randf_range(-4,4))
			var size := rng.randf_range(.73,1.08)+.12*curve
			x += rng.randf_range(39,52)+4*size
			if rng.randf() < .055:
				continue
			if rng.randf() < .18:
				size *= .61
			_shadow(batch,root+Vector2(4,-1),Vector2(25,10)*size)
			var tint := Color("64704e").lerp(Color("959153"),rng.randf())
			var turn := rng.randf_range(0,TAU)
			for n in 13:
				var radius := 1.-n*.054
				var theta := turn+n*2.4+rng.randf_range(-.28,.28)
				var reach := Vector2(cos(theta)*23,sin(theta)*15-5)*radius*size
				var light := .13*maxf(0,-sin(theta)) + rng.randf_range(-.09,.08)
				var ink := tint.lerp(Color("c0bf80"),1.-radius+light)
				_leaf(batch,root-Vector2(0,(3+n*.9)*size),reach,(6.+5.*radius)*size,ink)
			if size > .67:
				var heart := root-Vector2(0,14)*size
				for j in 5:
					var r := Vector2.from_angle(turn+j*2.39)*size*(9.-j)
					_leaf(batch,heart,r,5.*size,Color("919a60").lerp(Color("d4ce92"),.18*j))


# 每片葉沿葉脈分段，兩側一明一暗。只在受光側留一小段葉緣。
func _leaf(batch: Batch, base: Vector2, reach: Vector2, width: float, ink: Color) -> void:
	var n := reach.orthogonal().normalized()*width
	if n.y > 0:
		n = -n
	var mid := base + reach*.58 + n*.14
	var tip := base + reach
	for side: float in [-1.,1.]:
		var flank := n*side
		var a := base + reach*.22 + flank*.52
		var b := base + reach*.53 + flank*.85
		var c := base + reach*.83 + flank*.68
		var d := base + reach*.95 + flank*.35
		var tone := ink.darkened(.26) if side<0 else ink
		batch.polygon([base,a,b,mid],tone.darkened(.17))
		batch.polygon([mid,b,c,d,tip],tone)
		if side>0:
			batch.stroke(b,c,tone.lightened(.18),1.15)
			batch.stroke(mid,c,tone.lightened(.1),.82)
	batch.stroke(base.lerp(mid,.52),mid,ink.lightened(.21),1.15)
	batch.stroke(mid,tip,ink.lightened(.13),.76)


func _trellis(batch: Batch, area: Rect2, rng: RandomNumberGenerator) -> void:
	for row in 2:
		var start := area.position+Vector2(17,91+row*104)
		var count := 7
		var gap := (area.size.x-68)/(count-1)
		var ridge := PackedVector2Array()
		var roots := PackedVector2Array()
		for i in count:
			var p := start + Vector2(i*gap+rng.randf_range(-4,4),rng.randf_range(-4,5))
			roots.append(p)
			ridge.append(p+Vector2(rng.randf_range(13,20),-84+sin(i*1.2+row)*3))
		for i in count:
			var top := ridge[i]
			var root := roots[i]
			var back := root+Vector2(32,-12)
			_shadow(batch,root+Vector2(14,-3),Vector2(28,8))
			batch.stroke(back,back+Vector2(44,-24),Color("201d1647"),4)
			for base: Vector2 in [back,root]:
				var end := top+(top-base).normalized()*rng.randf_range(4,11)
				batch.stroke(base,end,Color("3e3426"),5.6)
				batch.stroke(base,end,Color("977b54"),3.6)
				batch.stroke(base-Vector2.RIGHT,end-Vector2.RIGHT,Color("c2aa76"),1.1)
			if i>0:
				var last := ridge[i-1]
				batch.stroke(last-Vector2(4,0),top+Vector2(7,0),Color("483827"),5)
				batch.stroke(last-Vector2(4,1),top+Vector2(7,-1),Color("ad9064"),2.6)
				var knot := last.lerp(top,.5)+Vector2(0,39)
				for point in [last,top]:
					batch.stroke(point+Vector2(0,35),knot,Color("9c865e"),1.7)
			for j in 3:
				batch.stroke(top+Vector2(-5,j*2-3),top+Vector2(5,j*2),Color("675037"),1.7)
		for i in count:
			_vine(batch,roots[i],ridge[i],rng)
			if rng.randf()<.68:
				_vine(batch,roots[i]+Vector2(32,-12),ridge[i].lerp(roots[i],.4),rng)


func _vine(batch: Batch, root: Vector2, top: Vector2, rng: RandomNumberGenerator) -> void:
	var height := rng.randf_range(.53,1.09)
	var last := root
	var tint := Color("565d34").lerp(Color("7c8246"),rng.randf())
	var count := int(height*13.)
	for j in count:
		var p := root.lerp(top,j/12.)+Vector2(sin(j*1.9)*3,0)
		batch.stroke(last,p,Color("848440"),2.3)
		last = p
		var tip := p+Vector2(rng.randf_range(8,17)*(-1 if j%2 else 1),rng.randf_range(-10,6))
		var ink := tint.lightened(rng.randf_range(0,.14))
		_leaf(batch,p,tip-p,rng.randf_range(4.7,8.4),ink)
		if rng.randf()<.19:
			var pod := p.lerp(tip,.73)
			batch.stroke(pod,pod+Vector2(-2,10),Color("b0a965"),2.1)
			batch.stroke(pod,pod+Vector2(1,2),Color("ecd5a9"),3)
