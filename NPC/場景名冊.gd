extends RefCounted

const Actor = preload("res://NPC/場景人物.gd")
const Profile = preload("res://NPC/角色資料.gd")
const Journal = preload("res://NPC/人物紀錄.gd")
const PROFILES := [
	preload("res://NPC/001_崔絲/角色資料.tres"),
	preload("res://NPC/002_赫爾歐伯斯/角色資料.tres"),
]

var actors: Dictionary[String, Actor] = {}
var opening_actor: Actor


func populate(profiles: Array, scene: String, period: String, areas: Dictionary,
		layers: Dictionary, light := Callable()) -> void:
	for person: Profile in profiles:
		if person == null or person.id.strip_edges().is_empty() or actors.has(person.id):
			continue
		var visit = person.routine.get(period)
		if not visit is Dictionary or visit.get("場景") != scene:
			continue
		var section = visit.get("區域")
		if not areas.has(section) or not layers.has(section):
			continue
		var area: Rect2 = areas[section]
		var point = visit.get("停留")
		var start = visit.get("起點", point)
		var bounds := Rect2(Vector2.ZERO, area.size)
		if not point is Vector2 or not start is Vector2 or not bounds.has_point(point) or not bounds.has_point(start):
			continue
		var actor: Actor
		if person.scene_motion != null:
			var base := person.scene_motion
			while base != null and base != Actor:
				base = base.get_base_script()
			if base == null or not person.scene_motion.can_instantiate():
				push_warning("%s 場景動作須繼承場景人物" % person.id)
				continue
			actor = person.scene_motion.new()
		elif person.scene_texture != null:
			actor = Actor.new()
		else:
			continue
		actor.setup(person, visit, area, light)
		if not actor.opening.is_empty():
			if opening_actor == null:
				opening_actor = actor
			else:
				actor.set_approach(1.0)
		actors[person.id] = actor
		layers[section].add_child(actor)


func obstacles() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for actor: Actor in actors.values():
		var box := actor.profile.collision_box
		if box.has_area():
			# 開場走動期間玩家尚未取得控制，尋路使用演出結束後的落點。
			box.position += actor.origin + actor.stop
			result.append(box)
	return result


func clicked(point: Vector2) -> Actor:
	var hit: Actor
	for actor: Actor in actors.values():
		var local := point - actor.at
		if actor.is_visible_in_tree() and (actor.profile.hit_box.has_point(local) or (actor.quest_marker and actor.MARKER_HIT.has_point(local))):
			hit = actor
	return hit


func nearest(player: Vector2, section: String, journal: Journal) -> Actor:
	var best: Actor
	var distance := INF
	for actor: Actor in actors.values():
		var gap := player.distance_squared_to(actor.at)
		if gap < distance and actor.can_talk(player, section, journal):
			best = actor
			distance = gap
	return best
