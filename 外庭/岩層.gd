@tool
extends "res://外庭/庭院物件.gd"

const STONE_INK = preload("res://外庭/岩面.gdshader")
const Batch = preload("res://外庭/碎石網格.gd")
var _scree: ArrayMesh
@export var bare_face := false

# 按石縫分段，僅調整地面以上的岩脊。沿用原本的岩腳、陰影及通行邊界。
const RIDGES := [
	[.98,1.,1.,.92,.97,1.],
	[1.14,1.28,1.16,.79,.65,.58],
	[.74,.8,1.02,1.08,.94,.87],
	[1.16,1.04,.92,.86,.79,.74],
]

func _ready() -> void:
	var art := get_node("外觀") as Sprite2D
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.round())
	var ink := ShaderMaterial.new()
	ink.shader = STONE_INK
	ink.set_shader_parameter("spacing", 2.65 / absf(scale.x))
	ink.set_shader_parameter("weather", .91 if bare_face else rng.randf())
	var outcrop := art.region_rect.position.x == 0.
	if absf(scale.x) > .38:
		_scree = _loose_stones(rng, outcrop)
	if outcrop:
		art.material = ink
		return
	var shape := get_index() % RIDGES.size()
	var ridge: Array = RIDGES[shape]
	var flip := shape == 1 or shape == 2
	var low := shape == 3
	var xs := [0.,117.,270.,427.,594.,768.]
	var face := Polygon2D.new()
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var panels := []
	for i in xs.size():
		var x: float = xs[i]
		var u := (0. if low else 768.) + x
		var tone := Color("d4d6cd") if shape == 1 else Color("eeeae2")
		for h: float in [0.,.5,1.]:
			vertices.append(Vector2((x-384.)*(-1. if flip else 1.), 78.-500.*h*ridge[i]))
			uv.append(Vector2(u,499.-h*498.))
			colors.append(tone.darkened((1.-h)*.18))
		if i > 0:
			for j in 2:
				var k := i*3+j
				panels.append(PackedInt32Array([k-3,k,k+1,k-2]))
	face.texture = art.texture
	face.material = ink
	face.texture_filter = art.texture_filter
	face.polygon = vertices
	face.uv = uv
	face.vertex_colors = colors
	face.polygons = panels
	art.hide()
	add_child(face)


# 小片剝落岩屑靠近岩腳，僅作地表細節，不另外擋路。
func _loose_stones(rng: RandomNumberGenerator, outcrop: bool) -> ArrayMesh:
	var chips := Batch.new()
	var foot := Vector2(rng.randf_range(-235,235), 12 if outcrop else 28)
	for i in rng.randi_range(5,10):
		var p := foot + Vector2(rng.randf_range(-58,70),rng.randf_range(-11,21))
		var r := rng.randf_range(3.,9.) if i else 15.
		chips.basis = Transform2D(rng.randf_range(-.25,.25),Vector2(r,r*.74),0,p)
		var tone := Color("675e51").lerp(Color("9a907b"),rng.randf())
		chips.polygon([Vector2(-1,0),Vector2(.7,-.8),Vector2(1.5,-.42),Vector2(.9,.34),Vector2(-.6,.48)],Color("211d1a85"))
		chips.polygon([Vector2(-1,0),Vector2(-.6,-1),Vector2(.5,-1.14),Vector2(1.,-.26),Vector2(.38,.28),Vector2(-.8,.19)],tone.darkened(.32))
		chips.polygon([Vector2(-1,0),Vector2(-.6,-1),Vector2(.5,-1.14),Vector2(.22,-.45)],tone)
		chips.stroke(Vector2(-.65,-.92),Vector2(.32,-1.08),tone.lightened(.20),.18)
	return chips.build()


func _draw() -> void:
	if _scree:
		draw_mesh(_scree,null)
