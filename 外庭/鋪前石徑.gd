@tool
extends Node2D

const Prop := preload("res://外庭/庭院物件.gd")
const GRAIN := preload("res://素材/村莊/碎石泥地.jpg")


func _ready() -> void:
	var shop := get_node("../鐵匠鋪") as Prop
	position = shop.position + shop.building.entrance


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7102
	# 由門前較整齊的踏石漸疏，轉入右方泥路。
	for row in 6:
		var offset := Vector2(2.25*row*row, row*19+11)
		var angle := -row*.12
		for j in 3:
			if row >= 3 and (j+row)%3 == 1:
				continue
			var p := offset + Vector2((j-1)*32,0).rotated(angle)
			draw_set_transform(p,angle + rng.randf_range(-.09,.09))
			var face := PackedVector2Array([Vector2(-16,-5),Vector2(-12,-9),
				Vector2(11,-9),Vector2(15,-4),Vector2(14,6),Vector2(8,8),
				Vector2(-11,8),Vector2(-16,4)])
			var uv := PackedVector2Array()
			for k in face.size():
				face[k] += Vector2(rng.randf_range(-2,2),rng.randf_range(-1,1))
				uv.append(Vector2(.5,.5) + (face[k]+p)/315.)
			var tone := Color("766a58").lerp(Color("aea289"),rng.randf())
			draw_colored_polygon(Transform2D(0,Vector2(1,2.6))*face,Color("372c2278"))
			draw_colored_polygon(face,tone)
			draw_colored_polygon(face,Color(1.3,1.45,1.61,.53),uv,GRAIN)
			draw_polyline(face,Color("4c413666"),1.4)
			draw_line(face[0],face[1],tone.lightened(.16),1.8)
			draw_line(face[1],face[2],tone.lightened(.22),1.4)
	draw_set_transform(Vector2.ZERO)
	# 鐵砧周圍散落的碎炭及焦痕。
	for i in 92:
		var p := Vector2(185+rng.randfn(0,43),absf(rng.randfn(0,25)))
		var size := rng.randf_range(1,3.6)
		draw_rect(Rect2(p, Vector2(size,size*.67)),Color("372c2496"))
