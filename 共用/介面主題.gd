extends RefCounted
## 共用介面。灰階按用途命名，命名頁與物品欄保留暖色，場景筆觸仍由各自的繪圖程式處理。
const StoryFont = preload("res://素材/字型/芫荽.ttf")
const StoryFontSupplement = preload("res://素材/字型/芫荽 補字.ttf")
const InterfaceFont = preload("res://素材/字型/Noto Sans TC.ttf")
const InterfaceFontSupplement = preload("res://素材/字型/Noto Sans TC 補字.ttf")

const TEXT := Color("#eeeeee")
const MUTED := Color("#a6a6a6")
const EMPHASIS := Color("#f5f5f5")
const READY := Color("#e4e4e4")
const RESOURCE := Color("#c7c7c7")
const WARNING := Color("#cccccc")
const BACKDROP := Color("#080808")
const PANEL := Color("#101010")
const INSET := Color("#0d0d0d")
const DIVIDER := Color("#333333")
const BORDER := Color("#666666")
const HUD_FILL := Color("#100f0fed")
const HUD_EDGE := Color("#8a765eab")
const HUD_ACCENT := Color("#cbb99a")
const HUD_HEALTH := Color("#bf796f")
const HUD_MANA := Color("#84a0b6")
const HUD_CHARGE := Color("#d4bd91")
const TRAINING_GROUND := Color("#0c0c0c")
const TRAINING_MARK := Color("#d9d9d9")
const LANDMARK := Color("#454545")
const GUIDE_ACCENT := Color("#e2ca9e")
const GUIDE_EDGE := Color("#685a43")
const WORLD_GROUND := Color("#0b0b0b")
const BAG_TEXT := Color("#eee7db")
const BAG_MUTED := Color("#b5a99b")
const BAG_ACCENT := Color("#d9bf99")
const BAG_EDGE := Color("#655647")
const CREATION_TEXT := Color("#f2e2c5")
const CREATION_ACCENT := Color("#e3b776")
const CREATION_MUTED := Color("#b9a48b")
const CREATION_EDGE := Color("#64503d")
const NAME_INK := Color("#141413")
const NAME_EDGE := Color("#8a765e")
const NAME_TEXT := Color("#eeeae3")
const NAME_QUIET := Color("#a9a39b")
const DEATH_TEXT := Color("#cfb7a3")
const DEATH_ACCENT := Color("#c87570")
const DEATH_INK := Color("#1a1318")
const DIALOGUE_TEXT := Color("#eee5d5")
const DIALOGUE_ACCENT := Color("#cfac7e")
const ROOM_LIGHT := Color("#dedede")

# 對話訊息欄
const DIALOGUE_PANEL := Color("#171717")
const PORTRAIT_BG := Color("#272526")
const DIALOGUE_INNER := Color("#363636")
const PORTRAIT_BORDER := Color("#535353")
const DIALOGUE_EDGE := Color("#777777")
const DIALOGUE_BORDER := Color("#868686")
const DIALOGUE_NAME := Color("#dedede")
const DIALOGUE_BODY := Color("#ededed")
const DIALOGUE_HINT := Color("#b0b0b0")
const HISTORY_PANEL := Color("#111111fa")
const HISTORY_NPC := Color("#d9bda1")
const HISTORY_PLAYER := Color("#b0c4cf")
const CHOICE_PANEL := Color("#131313fa")
const CHOICE_FOCUS := Color("#35302d")
const CHOICE_ACCENT := Color("#dec29c")
const CHOICE_KEY := Color("#baa58d")
const CHOICE_TEXT := Color("#cccccc")
const DIALOGUE_ARROW := Color("#cfcfcf")

# 床邊選項
const BED_PANEL := Color("#191816")
const BED_EDGE := Color("#b29977")
const BED_INNER := Color("#51453a")
const BED_DIVIDER := Color("#55493d")
const BED_FOCUS := Color("#3d342b")
const BED_TEXT := Color("#c4bab0")
const BED_HINT := Color("#b5aca1")

# 物品欄
const BAG_PANEL := Color("#171513")
const BAG_HEALTH := Color("#a46b65")
const BAG_MANA := Color("#7692aa")
const BAG_CHARGE := Color("#bb9b6e")
const BAG_RULE := Color("#4d4237")
const BAG_TRACK := Color("#3c332b")

# 開場劇情
const OPENING_TEXT := Color("#e1d9c9")
const OPENING_SKIP := Color("#c8bbab")


static func label(parent: Control, value: String, at: Vector2, width: float, points: int, tint: Color) -> Label:
	var node := Label.new()
	node.position = at
	node.size.x = width
	node.text = value
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", points)
	node.add_theme_color_override("font_color", tint)
	parent.add_child(node)
	return node


static func _start_surface(fill: Color, edge: Color) -> StyleBoxFlat:
	var surface := StyleBoxFlat.new()
	surface.bg_color = fill
	surface.border_color = edge
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(3)
	surface.content_margin_left = 22.0
	surface.content_margin_right = 51.0
	return surface


static func box(fill: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.border_color = border
	style.set_corner_radius_all(5)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	return style


static func _field_command_surface(fill: Color, border: Color) -> StyleBoxFlat:
	var style := box(fill, border)
	style.set_corner_radius_all(2)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	return style


static func build() -> Theme:
	var interface := Theme.new()
	var text_server := TextServerManager.get_primary_interface()
	var weight := text_server.name_to_tag("wght")
	var font := FontVariation.new()
	font.base_font = InterfaceFont
	font.variation_opentype = {weight: 450}
	var interface_fallback := font.duplicate() as FontVariation
	interface_fallback.base_font = InterfaceFontSupplement
	font.fallbacks = [interface_fallback]
	interface.default_font = font
	interface.default_font_size = 17
	var number_font := FontVariation.new()
	number_font.base_font = InterfaceFont
	number_font.variation_opentype = {weight: 500}
	number_font.opentype_features = {text_server.name_to_tag("tnum"): 1}
	var number_fallback := number_font.duplicate() as FontVariation
	number_fallback.base_font = InterfaceFontSupplement
	number_font.fallbacks = [number_fallback]
	interface.set_type_variation("FieldNumber", "Label")
	interface.set_font("font", "FieldNumber", number_font)
	var display_font := FontVariation.new()
	display_font.base_font = StoryFont
	display_font.variation_embolden = 0.25
	var display_fallback := display_font.duplicate() as FontVariation
	display_fallback.base_font = StoryFontSupplement
	display_font.fallbacks = [display_fallback, font]
	interface.set_type_variation("JourneyHeading", "Label")
	interface.set_font("font", "JourneyHeading", display_font)
	interface.set_type_variation("JourneyCommand", "Button")
	interface.set_font("font", "JourneyCommand", display_font)
	interface.set_stylebox("journey_frame", "Panel", box(PANEL, BORDER))
	interface.set_stylebox("normal", "Button", box(Color("#181818"), Color("#5a5a5a")))
	interface.set_stylebox("hover", "Button", box(Color("#252525"), READY))
	interface.set_stylebox("pressed", "Button", box(Color("#202020"), READY))
	interface.set_stylebox("disabled", "Button", box(Color("#151515"), DIVIDER))
	interface.set_type_variation("MenuBack", "JourneyCommand")
	interface.set_stylebox("normal", "MenuBack", box(Color("#152331"), Color("#546978")))
	interface.set_stylebox("hover", "MenuBack", box(Color("#243744"), EMPHASIS))
	interface.set_stylebox("pressed", "MenuBack", box(Color("#101b25"), BORDER))
	interface.set_type_variation("Primary", "JourneyCommand")
	interface.set_stylebox("normal", "Primary", box(Color("#d1ae73"), Color("#f0d599")))
	interface.set_stylebox("hover", "Primary", box(Color("#e8c88f"), Color("#fff0c6")))
	interface.set_stylebox("pressed", "Primary", box(Color("#b89357"), Color("#e8c88f")))
	interface.set_color("font_color", "Primary", BACKDROP)
	interface.set_color("font_hover_color", "Primary", BACKDROP)
	interface.set_color("font_pressed_color", "Primary", BACKDROP)
	interface.set_color("font_focus_color", "Primary", BACKDROP)
	interface.set_type_variation("DockButton", "JourneyCommand")
	interface.set_font("font", "DockButton", font)
	interface.set_stylebox("normal", "DockButton", box(Color("#111111"), Color("#5d5d5d")))
	interface.set_stylebox("hover", "DockButton", box(Color("#242424"), EMPHASIS))
	interface.set_stylebox("pressed", "DockButton", box(Color("#1b1b1b"), BORDER))
	interface.set_type_variation("DockPrimary", "DockButton")
	interface.set_stylebox("normal", "DockPrimary", box(Color("#191919"), Color("#e7e7e7")))
	interface.set_stylebox("hover", "DockPrimary", box(Color("#303030"), Color.WHITE))
	interface.set_stylebox("pressed", "DockPrimary", box(Color("#282828"), Color.WHITE))
	interface.set_type_variation("FieldCommand", "JourneyCommand")
	interface.set_font("font", "FieldCommand", font)
	interface.set_font_size("font_size", "FieldCommand", 15)
	interface.set_color("font_color", "FieldCommand", Color("#e8e0d3"))
	interface.set_stylebox("normal", "FieldCommand", _field_command_surface(Color("#191714"), Color("#625445")))
	interface.set_stylebox("hover", "FieldCommand", _field_command_surface(Color("#2c261d"), HUD_ACCENT))
	interface.set_stylebox("pressed", "FieldCommand", _field_command_surface(Color("#211c16"), Color("#ab9679")))
	interface.set_stylebox("disabled", "FieldCommand", _field_command_surface(Color("#141310"), Color("#3f3830")))
	interface.set_type_variation("FieldPrimary", "FieldCommand")
	interface.set_stylebox("normal", "FieldPrimary", _field_command_surface(Color("#282015"), Color("#ad9272")))
	interface.set_stylebox("hover", "FieldPrimary", _field_command_surface(Color("#352a1d"), HUD_ACCENT))
	var ring := box(Color.TRANSPARENT, EMPHASIS)
	ring.draw_center = false
	interface.set_stylebox("focus", "Button", ring)
	interface.set_color("font_color", "Button", TEXT)
	interface.set_color("font_hover_color", "Button", Color.WHITE)
	interface.set_color("font_disabled_color", "Button", Color("#898989"))
	interface.set_stylebox("normal", "LineEdit", box(Color("#0f1b27"), Color("#647887")))
	interface.set_stylebox("focus", "LineEdit", ring)
	interface.set_color("font_color", "LineEdit", TEXT)
	interface.set_color("font_placeholder_color", "LineEdit", MUTED)
	interface.set_type_variation("TitleStart", "JourneyCommand")
	interface.set_font_size("font_size", "TitleStart", 27)
	interface.set_color("font_color", "TitleStart", Color("#efe4cc"))
	interface.set_color("font_hover_color", "TitleStart", Color("#fff4d9"))
	interface.set_color("font_pressed_color", "TitleStart", Color("#fff4d9"))
	interface.set_color("font_focus_color", "TitleStart", Color("#efe4cc"))
	interface.set_color("font_disabled_color", "TitleStart", Color("#dfd4bb"))
	interface.set_stylebox("normal", "TitleStart", _start_surface(Color("#132325bb"), Color("#b8a783")))
	interface.set_stylebox("hover", "TitleStart", _start_surface(Color("#203638e6"), Color("#e6c995")))
	interface.set_stylebox("pressed", "TitleStart", _start_surface(Color("#122223ef"), Color("#f1d3a0")))
	interface.set_stylebox("disabled", "TitleStart", _start_surface(Color("#172827de"), Color("#b39d74")))
	var focus := _start_surface(Color.TRANSPARENT, Color("#e8d3a780"))
	focus.set_expand_margin_all(2)
	focus.draw_center = false
	interface.set_stylebox("focus", "TitleStart", focus)
	_creation_styles(interface)
	_death_styles(interface)
	return interface


static func _creation_styles(interface: Theme) -> void:
	interface.set_type_variation("CharacterName", "LineEdit")
	interface.set_font_size("font_size", "CharacterName", 25)
	interface.set_color("font_color", "CharacterName", NAME_TEXT)
	interface.set_color("font_placeholder_color", "CharacterName", NAME_QUIET)
	interface.set_color("caret_color", "CharacterName", HUD_ACCENT)
	interface.set_color("selection_color", "CharacterName", Color("#604f3c"))
	interface.set_stylebox("normal", "CharacterName", _surface(Color(NAME_INK, .96), NAME_EDGE))
	interface.set_stylebox("focus", "CharacterName", focus_ring(HUD_ACCENT, 2.0))
	interface.set_type_variation("WeaponArrow", "Button")
	interface.set_stylebox("normal", "WeaponArrow", StyleBoxEmpty.new())
	interface.set_stylebox("disabled", "WeaponArrow", StyleBoxEmpty.new())
	interface.set_stylebox("hover", "WeaponArrow", _surface(Color("#2b2117"), Color("#8b6a46")))
	interface.set_stylebox("pressed", "WeaponArrow", _surface(Color("#37261a"), CREATION_ACCENT))
	interface.set_stylebox("focus", "WeaponArrow", focus_ring())
	for primary: bool in [false, true]:
		var kind := "WeaponPrimary" if primary else "WeaponCommand"
		interface.set_type_variation(kind, "JourneyCommand")
		interface.set_color("font_color", kind, CREATION_TEXT)
		interface.set_color("font_hover_color", kind, Color.WHITE)
		interface.set_color("font_disabled_color", kind, Color("#9b8063"))
		interface.set_stylebox("normal", kind, _surface(Color("#5a3b22") if primary else Color("#15100d"),
			Color("#cb9557") if primary else CREATION_EDGE))
		interface.set_stylebox("hover", kind, _surface(Color("#764d2d") if primary else Color("#281c15"), CREATION_ACCENT))
		interface.set_stylebox("pressed", kind, _surface(Color("#352217"), CREATION_ACCENT))
		interface.set_stylebox("disabled", kind, _surface(Color("#21160f"), Color("#5e4631")))
		interface.set_stylebox("focus", kind, focus_ring())


static func _death_styles(interface: Theme) -> void:
	for primary: bool in [false, true]:
		var kind := "DeathPrimary" if primary else "DeathCommand"
		interface.set_type_variation(kind, "JourneyCommand")
		interface.set_font_size("font_size", kind, 18)
		interface.set_stylebox("normal", kind, _death_frame(Color("#48282d") if primary else Color("#171317"),
			Color("#a26869") if primary else Color("#5d484d")))
		interface.set_stylebox("hover", kind, _death_frame(Color("#704047"), Color("#cb8a82")))
		interface.set_stylebox("pressed", kind, _death_frame(Color("#382126"), DEATH_ACCENT))
		interface.set_stylebox("disabled", kind, _death_frame(Color("#2c1e23"), Color("#63474b")))


static func focus_ring(tint := CREATION_ACCENT, margin := 3.0) -> StyleBoxFlat:
	var ring := _surface(Color.TRANSPARENT, tint)
	ring.draw_center = false
	ring.set_expand_margin_all(margin)
	return ring


static func _surface(fill: Color, stroke: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 15
	style.content_margin_right = 15
	return style


static func _death_frame(fill: Color, line: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = line
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style
