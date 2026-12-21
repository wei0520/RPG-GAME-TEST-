@tool
extends "res://外庭/庭院物件.gd"

enum Form { COURT, HIGH, SPREAD, LEAN, FORK }
@export var form := Form.COURT
@export var square_atlas: Texture2D

# 從樹根往上依分枝高度排布。每列為高度、樹心偏移、左右枝幅。
# 兩套原畫的主枝分岔位置略有不同，根頸一律固定在碰撞中心。
const PROFILES := {
	Form.HIGH: [[0,0,1,1],[31,0,.81,.81],[83,1,.7,.74],[133,3,.78,.65],
			[199,7,.82,.73],[282,14,.78,.83],[348,21,.79,.79],[411,17,.76,.75]],
	Form.SPREAD: [[0,0,1,1],[23,0,1,1],[49,-4,1,1],[75,-14,1.04,.87],
			[130,-19,1.16,1.04],[185,-24,1.09,1.04],[218,-12,1,.88],[257,-7,1,.85]],
	Form.LEAN: [[0,0,1,1],[24,0,.87,.87],[61,5,.82,.84],[94,11,.87,.86],
			[150,16,.95,.9],[220,19,.93,.96],[275,26,.92,.94],[334,22,.86,.9]],
	Form.FORK: [[0,0,1,1],[32,0,.93,.93],[65,-9,.88,.94],[104,-15,.9,1.02],
			[166,-21,.88,1.12],[221,-22,.91,1.03],[272,-14,.89,.98],[332,-8,.86,.94]],
}


func _ready() -> void:
	var art := get_node("外觀") as Polygon2D
	var shade := get_node("樹影") as Polygon2D
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.round())
	var girth := absf(scale.x)
	art.set_instance_shader_parameter("pixel_step", 2.15 / girth)
	art.set_instance_shader_parameter("sun_patch", rng.randf_range(-7.,7.))
	art.set_instance_shader_parameter("depth", smoothstep(.74,1.22,girth))
	shade.set_instance_shader_parameter("slant", rng.randf_range(-.046,.046))
	if form == Form.COURT:
		return
	var oak := form == Form.LEAN or form == Form.SPREAD
	# 同一樹形也有不同的主幹轉折與迎風面。只在建立時取樣，根部不平移。
	var crook := rng.randf_range(-10.,10.)
	var turn := rng.randf_range(-12.,12.)
	var spread := rng.randf_range(-.12,.12)
	var squash := rng.randf_range(.70,.91) if form in [Form.FORK,Form.SPREAD] else rng.randf_range(.86,1.04)
	var limb := [0.,.24,1.,.52,-.17,-.36,-.22,-.10]
	var tips := [0.,rng.randf_range(-18.,13.),rng.randf_range(-8.,10.),
			rng.randf_range(-10.,13.),rng.randf_range(-16.,12.),0.]
	var region := Rect2(604,643,640,588) if oak else Rect2(0,0,1254,1254)
	if oak:
		art.texture = square_atlas
		shade.texture = square_atlas
	var rows: Array = PROFILES[form]
	var xs := [-172., -94., -27., 46., 122., 222.]
	var ys := [21., -24., -65., -104., -164., -239., -300., -373.]
	var points := PackedVector2Array()
	var shadow := PackedVector2Array()
	var uv := PackedVector2Array()
	var faces := []
	var bounds := Rect2()
	for j in rows.size():
		var row: Array = rows[j]
		for i in xs.size():
			var x: float = xs[i]
			var h: float = row[0]
			var offset: float = row[1]
			# 冠頂左右錯開，向陽的一枝伸得較遠。
			var crown := smoothstep(80.,270.,h)
			if form == Form.FORK:
				h += crown * [-2,2,6,0,-7,-12][i]
			elif form == Form.LEAN:
				h += crown * [-24,-13,0,9,14,8][i]
			elif form == Form.SPREAD:
				h += crown * [19,8,-3,1,-14,-33][i]
			offset += crook*limb[j] + turn*crown
			h += maxf(0.,h-119.)*(squash-1.) + crown*tips[i]
			var width: float = row[2 if x<0 else 3] + signf(x)*spread*crown
			var p := Vector2(offset+x*width, 12.-h)
			points.append(p)
			bounds = bounds.expand(p)
			shadow.append(Vector2(p.x + h*301./394., 12.-h*226./394.))
			var t := Vector2((x+172.)/394., (ys[j]+373.)/394.)
			uv.append(region.position + t*region.size)
			if i > 0 and j > 0:
				var k := points.size()-1
				faces.append(PackedInt32Array([k-xs.size()-1,k-xs.size(),k,k-1]))
	cover = bounds.grow(6)
	art.polygon = points
	shade.polygon = shadow
	for surface: Polygon2D in [art,shade]:
		surface.uv = uv
		surface.polygons = faces
	art.self_modulate = Color("e7e9dd") if oak else Color("edeee8")
