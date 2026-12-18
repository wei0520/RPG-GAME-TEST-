@tool
extends Node2D

# 在物件原點附近設定腳底阻擋範圍。每次讀取配置時連同位置一起換算。
const BuildingPlan = preload("res://共用/建築格局.gd")
@export var building: BuildingPlan
@export var footprints: Array[Rect2] = []
@export var cover := Rect2()
@export var fade_radius := 0.0

func add_barriers(paths, unit: float, parent_space := Transform2D.IDENTITY) -> void:
	var shapes := building.sections + building.canopies if building else footprints
	for shape in shapes:
		var box := (parent_space * transform) * shape
		paths._block(Rect2(box.position * unit, box.size * unit))


func follow(player: Vector2) -> void:
	if cover.size == Vector2.ZERO:
		return
	var local := transform.affine_inverse() * (player + Vector2(0,14))
	var behind := cover.has_point(local)
	if fade_radius > 0.0:
		var art := get_node("外觀") as CanvasItem
		art.z_index = 1 if behind else 0
		art.material.set_shader_parameter("hero", local - Vector2(0,18))
		art.material.set_shader_parameter("radius", fade_radius if behind else 0.0)
	else:
		z_index = 1 if behind else 0
		modulate.a = .40 if behind else 1.0
