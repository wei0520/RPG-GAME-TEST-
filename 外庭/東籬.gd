@tool
extends "res://外庭/庭院物件.gd"


func _draw() -> void:
	var c := self
	for i in 6:
		var y := 81.0*i
		if i < 5:
			for x in [-6.0,6.0]:
				c.draw_line(Vector2(x,y-23),Vector2(x,y+58),Color("2c2824"),8)
				c.draw_line(Vector2(x-1,y-23),Vector2(x-1,y+58),Color("736953"),4)
		c.draw_line(Vector2(0,y), Vector2(25,y+7),Color("292a2066"),10)
		c.draw_rect(Rect2(-8,y-46,16,46),Color("302d25"))
		c.draw_rect(Rect2(-6,y-46,8,45),Color("564c3d"))
		c.draw_rect(Rect2(-6,y-46,2,39),Color("81725d"))
		c.draw_rect(Rect2(-8,y-48,16,5),Color("938771"))
		c.draw_line(Vector2(-7,y-48),Vector2(7,y-48),Color("c2af8f"),1)
