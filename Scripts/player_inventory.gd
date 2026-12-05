extends Node

signal active_hotbar_changed(index: int)

const BAG_SIZE := 36
const HOTBAR_SIZE := 5
const EQUIP_SIZE := 6

var bag := Inventory.new(BAG_SIZE)
var hotbar := Inventory.new(HOTBAR_SIZE)
var equipment := Inventory.new(EQUIP_SIZE, true)
var active_hotbar := 0

func _ready() -> void:
	# Starting gear
	var suit := get_item(GameConst.ITEM_SPACE_SUIT)
	if suit:
		equipment.add_item(suit)
	var tool_item := get_item(GameConst.ITEM_OMNITOOL)
	if tool_item:
		hotbar.add_item(tool_item)

# Looks up an item by id. The .tres file name must match the id.
func get_item(id: StringName) -> ItemData:
	var path := "res://items/%s.tres" % id
	if ResourceLoader.exists(path):
		return load(path) as ItemData
	push_warning("PlayerInventory: no item with id '%s'" % id)
	return null

func set_active_hotbar(i: int) -> void:
	if i < 0 or i >= HOTBAR_SIZE:
		return
	active_hotbar = i
	active_hotbar_changed.emit(i)

func get_active_item() -> ItemData:
	return hotbar.get_slot(active_hotbar)

# Free slots in the bag plus the hotbar (loot overflows from the bag into the hotbar).
func free_slots() -> int:
	return bag.free_slots() + hotbar.free_slots()

func can_add(items: Array[ItemData]) -> bool:
	return items.size() <= free_slots()

# The single entry point for putting items into the player's inventory.
# All or nothing: returns false and adds nothing if they don't all fit.
func give(items: Array[ItemData]) -> bool:
	for item in items:
		if item == null:
			return false
	if not can_add(items):
		return false
	for item in items:
		if bag.add_item(item) == -1:
			hotbar.add_item(item)
	return true

func give_one(item: ItemData) -> bool:
	var items: Array[ItemData] = [item]
	return give(items)
