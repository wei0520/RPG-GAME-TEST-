@tool
extends Resource

# 俯視平面，單位為外庭配置像素，北上南下。每段矩形都要保留，不能取包圍盒。
@export var sections: Array[Rect2] = []
# 相連的屋簷工棚另列，不會在日後蓋室內時多出一間封閉房。
@export var canopies: Array[Rect2] = []
@export var entrance: Vector2
@export var windows: PackedVector2Array
# 正面屋頂只能看出煙囪的橫向位置，縱深留待室內設計。
@export var chimney_axes: PackedFloat32Array


# 以正門為室內座標原點，整棟等比放大，門窗也沿用相同轉換。
func indoor_point(point: Vector2, factor: float) -> Vector2:
	return (point - entrance) * factor


func indoor_sections(factor: float) -> Array[Rect2]:
	return _scaled(sections, factor)


func covered_sections(factor: float) -> Array[Rect2]:
	return _scaled(canopies, factor)


func _scaled(parts: Array[Rect2], factor: float) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for section in parts:
		result.append(Rect2(indoor_point(section.position, factor), section.size * factor))
	return result
