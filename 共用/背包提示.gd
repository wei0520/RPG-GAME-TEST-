extends TextureButton

const HOLD := 0.35
const TRAVEL := 1.0
const ART := [
	"......######......",
	".....#gccccg#.....",
	".....#c#..#c#.....",
	"...###b####b###...",
	"..#gffeeeeeeedc#..",
	"..#fedddddddddb#..",
	".##edddddddddcb##.",
	"#cbcedddddddcbbbc#",
	"#d#bccceeecccb#cd#",
	"#e#dcbbgygbbcd#bd#",
	"#d#eddcgygcdcd#bc#",
	"#c#dcccbgbcccb#bc#",
	"#b#bfeeeeeedcb#bb#",
	"#b#bedddddddcb#bb#",
	".##bccddddccbb###.",
	"..#bbbbbbbbbaa#...",
	"...###########....",
	".................."
]
var elapsed := 0.0
var unlocked := false
var exploring := false

func _ready() -> void:
	var palette := {"#":"24191d","a":"392429","b":"553034","c":"89472d","d":"b86736","e":"df9450","f":"ffd496","g":"f0b94e","y":"fff1b3"}
	var img := Image.create(18,18,false,Image.FORMAT_RGBA8)
	for y in 18:
		assert(ART[y].length() == 18)
		for x in 18:
			var ink: String = ART[y][x]
			if ink != ".":
				img.set_pixel(x,y,Color(palette[ink]))
	texture_normal = ImageTexture.create_from_image(img)
	texture_filter = TEXTURE_FILTER_NEAREST
	ignore_texture_size = true
	stretch_mode = STRETCH_SCALE
	focus_mode = FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	tooltip_text = "打開背包（B）"
	set_exploring(false)

func unlock() -> void:
	if unlocked:
		return
	unlocked = true
	set_exploring(exploring)

func set_exploring(enabled: bool) -> void:
	exploring = enabled
	visible = unlocked and enabled
	set_process(visible)
	if visible:
		_process(0.0)

func _process(delta: float) -> void:
	elapsed += delta
	var t := smoothstep(HOLD, HOLD + TRAVEL, elapsed)
	var viewport_size := get_parent_control().size
	var center := (viewport_size * Vector2(.62,.39)).lerp(Vector2(40,viewport_size.y * .62),t)
	center.y -= 34.0 * sin(PI*t)
	size = Vector2.ONE * roundf(lerpf(72,36,t))
	position = (center - size * .5).round()
	var pulse := maxf(0.0,elapsed-HOLD-TRAVEL)
	var light := 1.30 if is_hovered() else 1.0 + .18 * sin(pulse * 2.4)
	self_modulate = Color(light,light,light)
