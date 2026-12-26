extends RefCounted

const Copy = preload("res://文字/名稱文字.gd")
const Words = preload("res://文字/共用文字.gd")

enum Slot { WEAPON, HEAD, TORSO, HANDS, WAIST, LEGS, FEET, NECK, RING_ONE, RING_TWO, BAG_ONLY }
const Icons = preload("res://共用/物品圖示.gd")
enum Stat { MAX_HEALTH, STRENGTH, INTELLIGENCE, PHYSICAL_ATTACK, MAGIC_ATTACK, MAX_MANA }

const BAG_START := Slot.RING_TWO + 1
const Rules = preload("res://遊戲數值.gd")
const BAG_CAPACITY := Rules.BAG_CAPACITY
const STACK_LIMIT := 99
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
	var can_sell := true
	var can_drop := true
	var can_equip := true
	var can_use := true
	# 道具效果接收使用者，回傳 true 才扣除一件。尚未開放的道具保留空值。
	var use_effect: Callable
	var nutrition := 0
	var eat_seconds := 0.0
	var restore_mp := 0.0
	var food_buffs: Array[Dictionary] = []

	func _init(item_title: String, item_slot: Slot, bonuses: Dictionary[Stat, float] = {},
			item_weapon_id := -1, item_durability := 0) -> void:
		title = item_title
		slot = item_slot
		stats = bonuses
		weapon_id = item_weapon_id
		durability = item_durability

	func stack_limit() -> int:
		return STACK_LIMIT if slot == Slot.BAG_ONLY else 1

	func stacks_with(other: Item) -> bool:
		return other != null and slot == Slot.BAG_ONLY and other.slot == slot \
			and item_id != &"" and item_id == other.item_id \
			and can_sell == other.can_sell and can_drop == other.can_drop \
			and can_use == other.can_use and can_equip == other.can_equip \
			and nutrition == other.nutrition and eat_seconds == other.eat_seconds \
			and restore_mp == other.restore_mp and food_buffs == other.food_buffs \
			and stats == other.stats and use_effect == other.use_effect

	func copy_stack(count: int) -> Item:
		var part := Item.new(title, slot, stats.duplicate(), weapon_id, durability)
		part.item_id = item_id
		part.amount = count
		part.can_sell = can_sell
		part.can_drop = can_drop
		part.can_equip = can_equip
		part.can_use = can_use
		part.use_effect = use_effect
		part.nutrition = nutrition
		part.eat_seconds = eat_seconds
		part.restore_mp = restore_mp
		part.food_buffs = food_buffs.duplicate(true)
		return part


signal capacity_changed

var _items: Array[Item] = []
var gold := 0
var silver := 0
var copper := 0
var _starter_issued := false
var life := preload("res://生存狀態.gd").new()
var quests := preload("res://任務紀錄.gd").new()
var drop_revision := 0
var drops: Array[Drop] = []
var _next_drop := 1


func _init() -> void:
	_items.resize(CELL_COUNT)


# 同一趟旅程只配發一次。即使玩家卸下或耗盡耐久，換場也不補發。
func equip_starter_once(item: Item) -> void:
	if _starter_issued or item_at(Slot.WEAPON) != null:
		return
	_items[Slot.WEAPON] = item
	_starter_issued = true


# 整份贈禮先確認有空位，避免只收到錢卻將物品記為已領取。
func receive_gifts(items: Dictionary) -> bool:
	var incoming: Array[Item] = []
	for key in items:
		var id := StringName(key)
		var count := int(items[key])
		if count <= 0 or id in [Icons.SILVER, &"gold", &"copper"]:
			continue
		if not Icons.TITLES.has(id):
			return false
		var item := Item.new(Icons.TITLES[id], Slot.BAG_ONLY)
		item.item_id = id
		if id in [Icons.KNIVES, Icons.CLEAN_KNIVES]:
			item.can_sell = false
			item.can_drop = false
			item.can_equip = false
			item.can_use = false
		if id == Icons.BREAD:
			item.nutrition = 5
			item.eat_seconds = 2.0
		item.amount = count
		incoming.append(item)
	var slots_needed := 0
	for item in incoming:
		slots_needed += _slots_needed(item)
	if slots_needed > bag_capacity() - bag_used():
		return false
	for item in incoming:
		store(item)
	silver += maxi(0, items.get(Icons.SILVER, 0))
	gold += maxi(0, items.get(&"gold", 0))
	copper += maxi(0, items.get(&"copper", 0))
	return true


func bag_capacity() -> int:
	return _items.size() - BAG_START


# 縮減時只搬移超出範圍的物品，空間不足就維持原狀。
func resize_bag(capacity: int) -> bool:
	if capacity < BAG_CAPACITY or capacity < bag_used() or life.meal_cell >= BAG_START + capacity:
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


# 先計算現有堆疊可容納的數量，再決定要留幾格。空間不足時整筆不變。
func _slots_needed(item: Item) -> int:
	var remaining := item.amount
	for cell in range(BAG_START, _items.size()):
		var stack := _items[cell]
		if item.stacks_with(stack):
			remaining -= stack.stack_limit() - stack.amount
	return ceili(float(maxi(0, remaining)) / item.stack_limit())


func store(item: Item) -> int:
	if item == null or item.amount <= 0 or _items.has(item):
		return -1
	if item.slot != Slot.BAG_ONLY and item.amount != 1:
		return -1
	if _slots_needed(item) > bag_capacity() - bag_used():
		return -1
	var remaining := item.amount
	var first := -1
	for cell in range(BAG_START, _items.size()):
		var stack := _items[cell]
		if not item.stacks_with(stack) or stack.amount >= stack.stack_limit():
			continue
		var added := mini(remaining, stack.stack_limit() - stack.amount)
		stack.amount += added
		remaining -= added
		if first < 0:
			first = cell
		if remaining == 0:
			return first
	while remaining > 0:
		var cell := first_bag_space()
		var count := mini(remaining, item.stack_limit())
		if first < 0:
			first = cell
			item.amount = count
			_items[cell] = item
		else:
			_items[cell] = item.copy_stack(count)
		remaining -= count
	return first


func split_stack(source: int, count: int) -> int:
	var item := item_at(source)
	var target := first_bag_space()
	if source == life.meal_cell or source < BAG_START or target < 0 or item == null or item.slot != Slot.BAG_ONLY \
			or count < 1 or count >= item.amount:
		return -1
	_items[target] = item.copy_stack(count)
	item.amount -= count
	return target


func remove_from_bag(cell: int, count: int) -> bool:
	var item := item_at(cell)
	if cell == life.meal_cell or cell < BAG_START or item == null or count < 1 or count > item.amount:
		return false
	if item.amount == count:
		_items[cell] = null
	else:
		item.amount -= count
	return true


func bag_used() -> int:
	var used := 0
	for cell in range(BAG_START, _items.size()):
		used += int(_items[cell] != null)
	return used


func equip_target(item: Item) -> int:
	if not item.can_equip or item.slot == Slot.BAG_ONLY:
		return -1
	if item.slot == Slot.RING_ONE and _items[Slot.RING_ONE] != null and _items[Slot.RING_TWO] == null:
		return Slot.RING_TWO
	return item.slot


func can_move(source: int, target: int) -> bool:
	if source == life.meal_cell or target == life.meal_cell: return false
	var item := item_at(source)
	if item != null and item.stacks_with(item_at(target)) and _items[target].amount >= item.stack_limit():
		return false
	return item != null and target >= 0 and target < _items.size() and source != target \
		and _fits(item, target) and _fits(_items[target], source)


func move(source: int, target: int) -> bool:
	if not can_move(source, target):
		return false
	var displaced := _items[target]
	var item := _items[source]
	if item.stacks_with(displaced):
		var moved := mini(item.amount, displaced.stack_limit() - displaced.amount)
		displaced.amount += moved
		return remove_from_bag(source, moved)
	_items[target] = item
	_items[source] = displaced
	return true


# 掉落時保留物件本身與所有裝備詞條。部分拿取不更換掉落 ID 或到期時間。
class Drop extends RefCounted:
	var id: int
	var scene: StringName
	var at: Vector2
	var origin: Vector2
	var item: Item
	var born: float
	var expires: float


func drop(cell: int, count: int, scene: StringName, origin: Vector2, at: Vector2) -> Drop:
	var item := item_at(cell)
	if item == null or not item.can_drop or scene == &"" or not at.is_finite() or cell < BAG_START or cell == life.meal_cell:
		return null
	if count <= 0 or count > item.amount: return null
	var entry := Drop.new()
	entry.item = item if item.amount == count else item.copy_stack(count)
	if not remove_from_bag(cell, count): return null
	entry.id = _next_drop
	_next_drop += 1
	entry.scene = scene
	entry.origin = origin
	entry.at = at
	entry.born = life.now
	entry.expires = entry.born + 300.0
	drops.append(entry)
	drop_revision += 1
	return entry


func expire_drops() -> void:
	# 所有物品的有效期相同，依丟棄時間附加，首筆未到期即可略過整批。
	if drops.is_empty() or drops[0].expires > life.now + life.EPS: return
	var expired := 1
	while expired < drops.size() and drops[expired].expires <= life.now + life.EPS:
		expired += 1
	drops = drops.slice(expired)
	drop_revision += 1


func pickup(entry: Drop, count: int, scene: StringName, at: Vector2) -> int:
	if entry == null or entry.scene != scene or not drops.has(entry) or entry.expires <= life.now + life.EPS \
			or at.distance_to(entry.at) > Rules.UNIT or count <= 0:
		return 0
	var item := entry.item
	var room := (bag_capacity() - bag_used()) * item.stack_limit()
	for i in range(BAG_START, _items.size()):
		if item.stacks_with(_items[i]):
			room += item.stack_limit() - _items[i].amount
	var take := mini(mini(room, count), item.amount)
	if take <= 0: return 0
	var all := take == item.amount
	if store(item if all else item.copy_stack(take)) < 0: return 0
	drop_revision += 1
	if all: drops.erase(entry)
	else: item.amount -= take
	return take


func equipped_stats() -> Dictionary[Stat, float]:
	var totals: Dictionary[Stat, float] = {}
	for cell in range(BAG_START):
		var item := _items[cell]
		if item != null:
			for stat in item.stats:
				totals[stat] = totals.get(stat, 0.0) + item.stats[stat]
	return totals


func _fits(item: Item, cell: int) -> bool:
	if item == null or cell >= BAG_START: return true
	if not item.can_equip: return false
	return item.slot == cell \
		or (item.slot == Slot.RING_ONE and cell == Slot.RING_TWO)

func _old_knife() -> Item:
	if quests.at_step(quests.KNIVES,1):
		for cell in range(BAG_START,_items.size()):
			var item := _items[cell]
			if item != null and item.item_id == Icons.KNIVES and item.amount == 1:
				return item
	return null

func has_old_knife() -> bool:
	return _old_knife() != null

func sharpen_knife() -> bool:
	var item := _old_knife()
	if item == null: return false
	item.item_id = Icons.CLEAN_KNIVES
	item.title = Icons.TITLES[item.item_id]
	return quests.finish(quests.KNIVES)