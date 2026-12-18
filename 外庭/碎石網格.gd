@tool
extends RefCounted

# 合併同一材質的凸多邊形。建立後只讓場景保留 ArrayMesh。
var basis := Transform2D.IDENTITY
var _positions := PackedVector2Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _indices := PackedInt32Array()


func polygon(points: PackedVector2Array, tone: Color, uv := PackedVector2Array()) -> void:
	var start := _positions.size()
	_positions.append_array(basis * points)
	_uv.append_array(uv)
	for i in points.size():
		_colors.append(tone)
		if i >= 2:
			_indices.append(start)
			_indices.append(start+i-1)
			_indices.append(start+i)


func stroke(a: Vector2, b: Vector2, tone: Color, width: float) -> void:
	var n := (b-a).orthogonal().normalized() * (width*.5)
	polygon([a+n,b+n,b-n,a-n],tone)


func build() -> ArrayMesh:
	var result := ArrayMesh.new()
	if _positions.is_empty():
		return result
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	if not _uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = _uv
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result
