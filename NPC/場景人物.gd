extends Node2D

const Profile = preload("res://NPC/角色資料.gd")
const Journal = preload("res://NPC/人物紀錄.gd")

var profile: Profile
var section: String
var origin: Vector2
var start: Vector2
var stop: Vector2
var at: Vector2:
	get: return origin + position
var talk: String
var first_talk: String
var opening: String
var quest_id: String
var quest_event: String
var quest_marker := false
const MARKER_HIT := Rect2(-10,-51,20,25)
var approach := 1.0
var alarm := 0.0
var illumination: Callable


func setup(person: Profile, visit: Dictionary, area: Rect2, light: Callable) -> void:
	profile = person
	section = visit["區域"]
	origin = area.position
	stop = visit["停留"]
	start = visit.get("起點", stop)
	illumination = light
	talk = visit.get("交談", "")
	first_talk = visit.get("首次交談", "")
	quest_id = visit.get("可接任務", "")
	quest_event = visit.get("任務對話", "")
	if profile.scene(quest_event).is_empty():
		quest_event = ""
	opening = visit.get("開場對話", "")
	if profile.scene(talk).is_empty():
		talk = ""
	if profile.scene(first_talk).is_empty():
		first_talk = ""
	if profile.scene(opening).is_empty():
		opening = ""
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_approach(0.0 if not opening.is_empty() else 1.0)


func set_approach(progress: float, alert := 0.0) -> void:
	approach = clampf(progress, 0, 1)
	position = start.lerp(stop, approach) if approach < 1.0 else stop
	alarm = alert
	queue_redraw()


func talk_event(journal: Journal) -> String:
	if not first_talk.is_empty() and not journal.completed(profile.id, first_talk):
		return first_talk
	var quests = journal.loadout.quests
	if not quest_event.is_empty() and quests.definitions.has(quest_id) and quests.available(quest_id, journal.loadout.life.now):
		return quest_event
	return talk


func update_marker(exploring: bool, journal: Journal) -> void:
	var offered := exploring and not quest_event.is_empty() and talk_event(journal) == quest_event
	if quest_marker != offered:
		quest_marker = offered
		queue_redraw()


func can_talk(player: Vector2, place: String, journal: Journal) -> bool:
	return place == section and approach >= 1.0 and not talk_event(journal).is_empty() \
		and profile.interaction_range > 0 and is_visible_in_tree() \
		and player.distance_squared_to(at) <= profile.interaction_range * profile.interaction_range


func player_entered() -> void:
	pass


func change(_mood: String) -> void:
	pass


func _draw() -> void:
	var light: float = illumination.call(at) if illumination.is_valid() else 1.0
	paint(Vector2.ZERO, approach, light)
	if alarm > .01:
		_draw_alarm(alarm, Color.WHITE)
	elif quest_marker and approach >= 1.0:
		_draw_alarm(1.0, Color("#f5ce76"))


func paint(anchor: Vector2, _progress: float, light: float) -> void:
	var image := profile.scene_texture
	if image != null:
		draw_texture(image, anchor - image.get_size() * .5, Color("e9e4e3").lerp(Color.WHITE, light))


func _draw_alarm(strength: float, ink: Color) -> void:
	draw_set_transform(Vector2(0, -39 if quest_marker else -36 + 6 * (1 - strength)), 0.0 if quest_marker else .11, Vector2.ONE * (.72 + .28 * strength))
	var stroke := PackedVector2Array([Vector2(-2, -10), Vector2(2.4, -10), Vector2(1, 1), Vector2(-.9, 1)])
	draw_line(Vector2(0, -10), Vector2(0, 1), Color(Color.BLACK, strength), 6.5, true)
	draw_colored_polygon(stroke, Color(ink, strength))
	draw_circle(Vector2(0, 5.5), 3.2, Color(Color.BLACK, strength), true, -1, true)
	draw_circle(Vector2(0, 5.5), 1.8, Color(ink, strength), true, -1, true)
	draw_set_transform(Vector2.ZERO)
