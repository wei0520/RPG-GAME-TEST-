@tool
extends "res://外庭/庭院物件.gd"

enum Form { COURT, HIGH, SPREAD, LEAN, FORK }
@export var form := Form.COURT
@export var elm: Texture2D

const CELL := Vector2(512, 480)


func _ready() -> void:
	var art := get_node("外觀") as Polygon2D
	var shade := get_node("樹影") as Polygon2D
	var factor := scale.abs()
	# 原配置的比例仍負責根部碰撞，枝葉只選圖集中的尺寸，絕不拉伸。
	var row := 0 if factor.x < .86 else (2 if factor.x >= 1.13 else 1)
	var column := 1 if form == Form.COURT else form - 1
	var span := CELL
	var root := Vector2(256, 466)
	var origin := CELL * Vector2(column, row)
	var bounds := Vector2([282., 363., 450.][row], [270., 344., 417.][row])
	bounds *= Vector2([.83,1.,.92,.96][column], [1.,.88,.96,.92][column])
	if elm:
		art.texture = elm
		span = elm.get_size()
		root = Vector2(188, 337)
		origin = Vector2.ZERO
		bounds = Vector2(364, 327)
	var vertices := PackedVector2Array()
	var projection := PackedVector2Array()
	var uv := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO, Vector2(span.x,0), span, Vector2(0,span.y)]:
		var offset := corner - root
		vertices.append(offset / factor)
		var dx := -offset.y * .76 * signf(scale.x)
		projection.append(Vector2(offset.x+dx, offset.y*.55))
		uv.append(origin + corner)
	# 接地影和投影的座標以村莊像素為單位。父節點的碰撞縮放不改變格距。
	shade.scale = Vector2.ONE / factor
	var contact := get_node("貼地影") as Polygon2D
	contact.scale = shade.scale
	contact.position = Vector2(0, -4) / factor
	var w := roundf(bounds.x * .225)
	var h := roundf(bounds.y * .045)
	contact.polygon = PackedVector2Array([Vector2(-w,-h), Vector2(w,-h), Vector2(w,h), Vector2(-w,h)])
	for layer: Polygon2D in [art, shade]:
		layer.texture_filter = TEXTURE_FILTER_NEAREST
		layer.texture = art.texture
		layer.polygon = vertices if layer == art else projection
		layer.uv = uv
	cover = Rect2(Vector2(-bounds.x*.5,-bounds.y)/factor, bounds/factor)
