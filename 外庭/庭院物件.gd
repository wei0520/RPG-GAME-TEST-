@tool
extends Node2D

# 在物件原點附近設定腳底阻擋範圍。每次讀取配置時連同位置一起換算。
const BuildingPlan = preload("res://共用/建築格局.gd")
@export var building: BuildingPlan
@export var footprints: Array[Rect2] = []
@export var cover := Rect2()
@export var fade_radius := 0.0
# 站在屋簷下的人物和前景道具要跟著外牆一起升降，保留原本的節點順序。
@export var facade_layers: Array[NodePath] = []

func add_barriers(paths, unit: float, parent_space := Transform2D.IDENTITY) -> void:
	var shapes := building.sections + building.canopies if building else footprints
	for shape in shapes:
		var box := (parent_space * transform) * shape
		paths._block(Rect2(box.position * unit, box.size * unit))


var _in_range := false

func follow(player: Vector2) -> void:
	if cover.size == Vector2.ZERO:
		return
	var local := transform.affine_inverse() * (player + Vector2(0,14))
	# 以地面距離淡入，負縮放的鏡像和不同大小的物件使用同樣的過渡寬度。
	var side := minf(local.x - cover.position.x, cover.end.x - local.x) * absf(scale.x)
	var top := (local.y - cover.position.y) * absf(scale.y)
	var bottom := (cover.end.y - local.y) * absf(scale.y)
	var edge := minf(side, top)
	if (edge < -55. or bottom < -6.) and not _in_range: return
	var amount := smoothstep(-55.,12.,edge) * smoothstep(-6.,24.,bottom)
	_in_range = amount > 0.
	var behind := _in_range
	if fade_radius > 0.0:
		var art := get_node("外觀") as CanvasItem
		var layer := 1 if behind else 0
		if art.z_index != layer:
			art.z_index = layer
			for path in facade_layers:
				var visual := get_node(path) as CanvasItem
				visual.z_index = layer
		art.material.set_shader_parameter("hero", local - Vector2(0,18./absf(scale.y)))
		art.material.set_shader_parameter("radius", fade_radius * amount)
	else:
		# 不再把整片岩壁、灌木及其落影拉到相鄰景物之上。
		var opacity := 1. - .34 * amount
		if not is_equal_approx(modulate.a,opacity):
			modulate.a = opacity
