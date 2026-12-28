@tool
extends Sprite2D

const Prop := preload("res://外庭/庭院物件.gd")
const DOOR_IN_TEXTURE := Vector2(262, 32)


func _ready() -> void:
	var shop := get_node("../鐵匠鋪") as Prop
	position = shop.position + shop.building.entrance
	offset = -DOOR_IN_TEXTURE
