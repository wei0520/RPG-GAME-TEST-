@tool
extends "res://外庭/庭院物件.gd"

const Batch = preload("res://外庭/碎石網格.gd")
const LEAVES := [Color("606044"),Color("74724d"),Color("8d8758"),Color("aca066")]
var _blades: ArrayMesh
@export_enum("草葉", "開花高草", "矮花叢") var bloom := 0


func _ready() -> void:
	# 保留部分開花的高草，其餘依落點畫出較矮的草窩或疏穗。只在進場建一次。
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.round())
	if bloom == 1:
		return
	$外觀.hide()
	$落影.hide()
	var batch := Batch.new()
	var tall := bloom == 0 and rng.randf() < .42
	var count := rng.randi_range(2,5)
	var lean := rng.randf_range(-.27,.35)
	var width := rng.randf_range(72,125)
	var group := rng.randi_range(0,count-1)
	for i in count:
		var base := Vector2((i-(count-1)*.5)*width+rng.randf_range(-43,43),rng.randf_range(-44,27))
		var height := rng.randf_range(78,171) * (1.30 if tall else .85)
		if i != group and rng.randf() < .32:
			height *= .49
		batch.polygon([base+Vector2(-96,1),base+Vector2(-32,-42),base+Vector2(120,-21),
				base+Vector2(74,12),base+Vector2(-64,22)],Color("2a291b2c"))
		for blade in rng.randi_range(12,27):
			var spread := rng.randf_range(-1.,1.)
			var start := base + Vector2(spread*61,rng.randf_range(-20,9))
			var h := height*rng.randf_range(.45,1.12)*(1.-.39*absf(spread))
			var knee := start + Vector2((spread+lean)*28,-h*.58)
			var bend := start + Vector2((spread+lean)*61,-h*.89)
			var tip := start + Vector2((spread+lean)*107,-h)
			var w := rng.randf_range(5,10)
			var tone: Color = LEAVES[rng.randi_range(0,3)]
			batch.stroke(start,knee,tone.darkened(.13),w)
			batch.stroke(knee,bend,tone,w*.72)
			batch.polygon([bend-Vector2(w*.33,2),bend+Vector2(w*.33,-2),tip],tone.lightened(.09))
			if blade%5 == 0:
				batch.stroke(knee,bend,tone.lightened(.17),3.)
		if bloom == 2:
			var flowers := rng.randi_range(4,7) if i == group else rng.randi_range(0,2)
			for j in flowers:
				var tip := base+Vector2(rng.randf_range(-83,83),-height*rng.randf_range(.66,1.36))
				var petal := Color("cbb989").lerp(Color("f3e8ca"),rng.randf())
				var size := rng.randf_range(7.,13.)
				batch.stroke(base,tip,Color("847c4a"),5.)
				batch.stroke(tip-Vector2(size,0),tip+Vector2(size,0),petal,size*.69)
				batch.stroke(tip-Vector2(0,size*.77),tip+Vector2(0,size*.77),petal,size*.82)
				batch.stroke(tip-Vector2(3,0),tip+Vector2(3,0),Color("bb853c"),6.)
		if tall:
			for stem in rng.randi_range(1,3):
				var bend := lean+rng.randf_range(-.4,.4)
				var joint := base + Vector2(bend*68,-height*.85)
				var end := joint + Vector2(bend*120,-rng.randf_range(44,87))
				batch.stroke(base,joint,Color("958651"),5)
				batch.stroke(joint,end,Color("b5a264"),4)
				for j in 4:
					var p := end.lerp(joint,.14*j)
					batch.stroke(p,p+Vector2(bend*26+(-8 if j%2 else 8),-13),Color("c5ad71"),7)
	_blades = batch.build()


func _draw() -> void:
	if _blades:
		draw_mesh(_blades,null)
