@tool
extends Node2D

const TIMBER := preload("res://素材/村莊/舊橋木板.jpg")
const River := preload("res://外庭/溪岸.gd")
const WIDTH := River.BRIDGE_HALF
const EDGE := River.RAIL
@export var front := false


func _draw() -> void:
	if front:
		_rail(EDGE)
		return
	# 橋樑底部陰影與橡木支撐。
	draw_colored_polygon([Vector2(-WIDTH,-EDGE),Vector2(WIDTH,-EDGE),Vector2(WIDTH+21,EDGE+19),Vector2(-WIDTH+33,EDGE+34)],Color("10191885"))
	for y in [-EDGE+4,EDGE+3]:
		draw_rect(Rect2(-WIDTH,y-9,2*WIDTH,24),Color("342a23"))
		draw_rect(Rect2(-WIDTH,y-6,2*WIDTH,15),Color("534235"))
	draw_texture_rect_region(TIMBER,Rect2(-WIDTH,EDGE+1,2*WIDTH,15),Rect2(12,590,1000,68),Color(.75,.79,.86))
	for i in 5:
		var x := lerpf(-WIDTH+6,WIDTH-6,i*.25)
		draw_rect(Rect2(x-8,EDGE,16,17),Color("352d26"))
		draw_rect(Rect2(x-6,EDGE+2,11,13),Color("665247"))
		draw_circle(Vector2(x-1,EDGE+10),1.8,Color("2d2926"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 62903
	# 從實木材質挑選不同木板，再加上釘孔、削角與磨耗。
	var seams := [0,140,258,379,484,590,712,817,922,1024]
	var count := 18
	var step := WIDTH*2/count
	for i in count:
		var x := -WIDTH+i*step
		var top := -EDGE+rng.randf_range(-2,1)
		var bottom := EDGE+rng.randf_range(-1,3)
		var w := step-1.1
		var face := PackedVector2Array([Vector2(x,top+2),Vector2(x+2,top),Vector2(x+w,top),Vector2(x+w,bottom-2),Vector2(x+w-2,bottom),Vector2(x,bottom)])
		var n := rng.randi_range(0,8)
		var uv := PackedVector2Array()
		var begin := rng.randf_range(.0,.29)
		for p in face:
			uv.append(Vector2(begin+(p.y-top)*.0053,lerpf(seams[n]+3,seams[n+1]-3,(p.x-x)/w)/1024.))
		var k := rng.randf_range(.91,1.14)
		draw_colored_polygon(face,Color(k,k*1.125,k*1.32),uv,TIMBER)
		draw_line(Vector2(x+1,top+2),Vector2(x+1,bottom-2),Color("d5b288a3"),1.5)
		draw_line(Vector2(x+w-1,top),Vector2(x+w-1,bottom-2),Color("3828199a"),2)
		for y in [top+10,bottom-9]:
			draw_circle(Vector2(x+6,y),1.7,Color("3b322a"))
			draw_circle(Vector2(x+6,y-.8),.85,Color("ab9981"))
		for j in 4:
			var p := Vector2(x+rng.randf_range(3,w-2),rng.randf_range(-48,24))
			draw_line(p,p+Vector2(0,rng.randf_range(8,34)),Color("ebdbb422"),1.2)
	# 靠水兩端顏色較深，扶手與立柱在橋面留下短影。
	for j in 5:
		var x := lerpf(-WIDTH+6,WIDTH-6,j*.25)
		draw_colored_polygon([Vector2(x-8,EDGE),Vector2(x+6,EDGE),
				Vector2(x+38,EDGE-22),Vector2(x+24,EDGE-22)],Color("31251e69"))
	for i in 8:
		var alpha := .15*(1.0-i/8.)
		for side: int in [-1,1]:
			draw_rect(Rect2(-WIDTH,side*(EDGE-i*3)-1,WIDTH*2,3),Color(.11,.10,.085,alpha))
	_rail(-EDGE)


func _rail(y: float) -> void:
	for h in [17,37]:
		draw_rect(Rect2(-WIDTH,y-h,WIDTH*2,10),Color("31291f"))
		draw_texture_rect_region(TIMBER,Rect2(-WIDTH,y-h,WIDTH*2,7),Rect2(40,383+h,940,55),Color(.94,1,1.13))
		draw_line(Vector2(-WIDTH,y-h),Vector2(WIDTH,y-h),Color("ac9879"),1.7)
		for n in 17:
			var start := fmod(n*77.1+h,324.)-WIDTH
			draw_line(Vector2(start,y-h+2),Vector2(start+11+n%7,y-h+3),Color("34271b88"),1.0)
	for i in 5:
		var x := lerpf(-WIDTH+6,WIDTH-6,i*.25)
		var tilt := .019*sin(i*5.3+y)
		draw_set_transform(Vector2(x,y),tilt)
		draw_rect(Rect2(-8,-46,16,54),Color("2e2823"))
		draw_texture_rect_region(TIMBER,Rect2(-6,-45,12,51),Rect2(210+i*36,116,30,252),Color(.97,1.08,1.18))
		draw_rect(Rect2(-6,-42,2,44),Color("a48b66"))
		draw_colored_polygon([Vector2(-8,-41),Vector2(-8,-47),Vector2(4,-49),Vector2(8,-47),Vector2(8,-42)],Color("ab9779"))
		draw_line(Vector2(-7,-46),Vector2(4,-48),Color("d1b997"),1.4)
		draw_line(Vector2(-3,-23),Vector2(-4,-8),Color("39292298"),1.1)
		draw_rect(Rect2(-8,-33,16,5),Color("423c33"))
		draw_line(Vector2(-7,-33),Vector2(5,-33),Color("97876d"),1)
		draw_circle(Vector2(0,-30),1.45,Color("c4b391"))
		draw_set_transform(Vector2.ZERO)
