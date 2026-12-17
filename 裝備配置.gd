extends RefCounted

const Copy = preload("res://文字/名稱文字.gd")
const Words = preload("res://文字/共用文字.gd")

enum Slot { WEAPON, HEAD, TORSO, HANDS, WAIST, LEGS, FEET, NECK, RING_ONE, RING_TWO, BAG_ONLY }
const Icons = preload("res://共用/物品圖示.gd")
enum Stat { MAX_HEALTH, STRENGTH, INTELLIGENCE, PHYSICAL_ATTACK, MAGIC_ATTACK, MAX_MANA }

const BAG_START := Slot.RING_TWO + 1
const Rules = preload("res://遊戲數值.gd")
const BAG_CAPACITY := Rules.BAG_CAPACITY
const CELL_COUNT := BAG_START + BAG_CAPACITY
const SLOT_NAMES := [Copy.Gear.WEAPON, Words.HEAD, Words.BODY, Copy.Gear.HANDS, Copy.Gear.WAIST, Words.LEGS, Copy.Gear.FEET, Copy.Gear.NECK, Copy.Gear.RING_ONE, Copy.Gear.RING_TWO]
const STAT_NAMES := {
	Stat.MAX_HEALTH: Copy.Gear.MAX_HEALTH,
	Stat.MAX_MANA: Copy.Gear.MAX_MANA,
	Stat.STRENGTH: Words.STRENGTH,
	Stat.INTELLIGENCE: Words.INTELLIGENCE,
	Stat.PHYSICAL_ATTACK: Copy.Gear.WEAPON_PHYSICAL,
	Stat.MAGIC_ATTACK: Copy.Gear.WEAPON_MAGIC,
}


class Item extends RefCounted:
	var title: String
	var slot: Slot
	var stats: Dictionary[Stat, float]
	var weapon_id: int
	var durability: int
	var item_id: StringName
	var amount := 1

	func _init(item_title: String, item_slot: Slot, bonuses: Dictionary[Stat, float] = {},
			item_weapon_id := -1, item_durability := 0) -> void:
		title = item_title
		slot = item_slot
		stats = bonuses
		weapon_id = item_weapon_id
		durability = item_durability


signal capacity_changed

var _items: Array[Item] = []
var gold := 0
var silver := 0
var copper := 0


func _init() -> void:
	_items.resize(CELL_COUNT)


# 每次建立新的林地裝備欄時，帶入這趟冒險已領取的贈禮。
func apply_gifts(gifts: Dictionary) -> void:
	silver = gifts.get(Icons.SILVER, 0)
	gold = gifts.get(&"gold", 0)
	copper = gifts.get(&"copper", 0)
	var count: int = gifts.get(Icons.BREAD, 0)
	if count > 0:
		var bread := Item.new(Icons.TITLES[Icons.BREAD], Slot.BAG_ONLY)
		bread.item_id = Icons.BREAD
		bread.amount = count
		store(bread)


func bag_capacity() -> int:
	return _items.size() - BAG_START


# 縮減時只搬移超出範圍的物品，空間不足就維持原狀。
func resize_bag(capacity: int) -> bool:
	if capacity < BAG_CAPACITY or capacity < bag_used():
		return false
	if capacity == bag_capacity():
		return true
	var end := BAG_START + capacity
	for cell in range(end, _items.size()):
		if _items[cell] != null:
			_items[first_bag_space()] = _items[cell]
			_items[cell] = null
	_items.resize(end)
	capacity_changed.emit()
	return true


func item_at(cell: int) -> Item:
	return _items[cell] if cell >= 0 and cell < _items.size() else null


func first_bag_space() -> int:
	for cell in range(BAG_START, _items.size()):
		if _items[cell] == null:
			return cell
	return -1


func store(item: Item) -> int:
	var cell := first_bag_space()
	if cell >= 0:
		_items[cell] = item
	return cell


func bag_used() -> int:
	var used := 0
	for cell in range(BAG_START, _items.size()):
		used += int(_items[cell] != null)
	return used


func equip_target(item: Item) -> int:
	if item.slot == Slot.BAG_ONLY:
		return -1
	if item.slot == Slot.RING_ONE and _items[Slot.RING_ONE] != null and _items[Slot.RING_TWO] == null:
		return Slot.RING_TWO
	return item.slot


func can_move(source: int, target: int) -> bool:
	var item := item_at(source)
	return item != null and target >= 0 and target < _items.size() and source != target \
		and _fits(item, target) and _fits(_items[target], source)


func move(source: int, target: int) -> bool:
	if not can_move(source, target):
		return false
	var displaced := _items[target]
	_items[target] = _items[source]
	_items[source] = displaced
	return true


func equipped_stats() -> Dictionary[Stat, float]:
	var totals: Dictionary[Stat, float] = {}
	for cell in range(BAG_START):
		var item := _items[cell]
		if item != null:
			for stat in item.stats:
				totals[stat] = totals.get(stat, 0.0) + item.stats[stat]
	return totals


func _fits(item: Item, cell: int) -> bool:
	return item == null or cell >= BAG_START or item.slot == cell \
		or (item.slot == Slot.RING_ONE and cell == Slot.RING_TWO)
