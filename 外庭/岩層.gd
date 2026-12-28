@tool
extends "res://外庭/庭院物件.gd"

@export var bare_face := false
@export var cliff := false
const CLIFF_WIDTHS := [288,352,416,496,576,672]
const ROCK_WIDTHS := [112,160,208,272,328,376,432]


func _ready() -> void:
	var art := get_node("外觀") as Sprite2D
	var factor := scale.abs()
	var widths := CLIFF_WIDTHS if cliff else ROCK_WIDTHS
	var cell := Vector2(752,320) if cliff else Vector2(496,160)
	var target := factor.x * 656.
	var row := 0
	for i in range(1,widths.size()):
		if absf(widths[i]-target) < absf(widths[row]-target):
			row = i
	# 裂隙、坡向與崩落石屑已烘在各款圖裡。保留原岩腳作碰撞。
	var variant := 3 if bare_face else posmod(hash(position.round()), 4)
	art.region_rect = Rect2(cell * Vector2(variant,row),cell)
	art.scale = Vector2.ONE / factor
	art.position = Vector2(-cell.x*.5, 13.-cell.y) / factor
	var size := Vector2(widths[row], widths[row]*(.43 if cliff else .32))
	cover = Rect2(Vector2(-size.x*.5,-size.y) / factor, size / factor)
