@tool
extends "res://外庭/庭院物件.gd"

const LINE_WIDTH := 184.0
var _time := 0.0
var _refresh := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	_time += delta
	if _time >= _refresh:
		_refresh = _time + 1.0 / 24.0
		queue_redraw()


func _draw() -> void:
	var c := self
	for x: float in [0,LINE_WIDTH]:
		c.draw_line(Vector2(x,0),Vector2(x+48,15),Color("28282555"),7)
		c.draw_rect(Rect2(x-4,-91,9,92),Color("352f29"))
		c.draw_rect(Rect2(x-3,-90,5,90),Color("635544"))
		c.draw_rect(Rect2(x-3,-90,1,89),Color("998873"))
		c.draw_rect(Rect2(x-4,-92,9,3),Color("ac9c7d"))
		for y in [-79,-76]:
			c.draw_line(Vector2(x-6,y),Vector2(x+6,y+1),Color("af9a78"),1.6)
		c.draw_line(Vector2(x-2,-69),Vector2(x-1,-25),Color("907454"),1)
		c.draw_line(Vector2(x+1,-72),Vector2(x,-13),Color("413834"),1)
		for i in 6:
			var root := Vector2(x-7+i*3,1)
			c.draw_line(root,root + Vector2((i-3)*1.4,-5-i%3*3),Color("696246"),1.7)
	var cord := PackedVector2Array()
	for i in 25:
		var s := i/24.0
		cord.append(Vector2(s*LINE_WIDTH,-77+8*sin(s*PI)))
	c.draw_polyline(cord,Color("302923"),2.4,true)
	c.draw_polyline(cord,Color("b29c7a"),.85,true)
	for i in 3:
		var x := [41.0,79.0,134.0][i] as float
		var p := Vector2(x,-77+8*sin(x/LINE_WIDTH*PI))
		var gust := (sin(_time*1.85-x*.012)+.35*sin(_time*3.1-x*.035))*(.58+.35*sin(_time*.8))
		var w := 24.0 if i==2 else 11.0
		var h := 55.0 if i==2 else 30.0
		var ink := [Color("c6bbaa"),Color("d4cbb8"),Color("aaa599")][i] as Color
		c.draw_colored_polygon([Vector2(x-w+10,4), Vector2(x+w+10,4),Vector2(x+w+35,12),Vector2(x-w+31,13)],Color("27251f64"))
		if i<2:
			for side in [-1,1]:
				var a := p+Vector2(side*8,1)
				c.draw_colored_polygon([a,a+Vector2(side*9,8),a+Vector2(side*5,13),a+Vector2(0,10)],ink.darkened(.1))
		# 掛點固定，摺痕和下襬依各自的長度擺動。
		for j in 8:
			var a := (j/4.0-1)*w
			var b := a+w*.25
			var f := (a/w+1)*.5
			var drift := gust*h*.14
			var l := Vector2(a+drift,h+sin(f*TAU+gust)*1.8)
			var r := Vector2(b+drift,h+sin((f+.125)*TAU+gust)*1.8)
			var shade := ink.lightened(.076*cos(j*2.15+gust)).darkened(.12*f + .11*absf(f-.45))
			c.draw_colored_polygon([p+Vector2(a,0),p+Vector2(b+.3,0),p+r+Vector2(.3,0),p+l],shade)
			c.draw_line(p+l,p+r,shade.darkened(.35),1)
		for side in [-1,1]:
			var corner := p+Vector2(w*side,0)
			var edge := corner+Vector2(gust*h*.14,h+sin(gust)*1.8)
			c.draw_line(corner,edge,ink.darkened(.41),1.2,true)
			c.draw_line(corner+Vector2(-side*2,3),edge+Vector2(-side*2,-1),ink.lightened(.17),1,true)
			c.draw_line(corner+Vector2(-side*3,2),corner+Vector2(-side*w*.65+gust,h*.46),ink.darkened(.19),.9,true)
			c.draw_line(corner+Vector2(-side*4,2),p+Vector2(0,4),ink.darkened(.22),.85,true)
		if i<2: c.draw_arc(p,4,0,PI,7,Color("756957"),2.5)
		for side in [-1,1]:
			c.draw_rect(Rect2(p+Vector2((w-3)*side-1,-3),Vector2(2.6,7)),Color("70563e"))
