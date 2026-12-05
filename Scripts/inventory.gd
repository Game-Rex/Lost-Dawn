class_name Inventory
extends RefCounted

signal slot_changed(index: int)

var slots: Array[ItemData] = []
var equipment_only := false # true = only equippable items can be placed here

func _init(size: int = 36, p_equipment_only := false) -> void:
	slots.resize(size)
	equipment_only = p_equipment_only

func slot_size() -> int:
	return slots.size()

func get_slot(i: int) -> ItemData:
	return slots[i]

func set_slot(i: int, item: ItemData) -> void:
	slots[i] = item
	slot_changed.emit(i)

func can_place(item: ItemData) -> bool:
	return item != null and (not equipment_only or item.equippable)

func first_empty() -> int:
	for i in slots.size():
		if slots[i] == null:
			return i
	return -1

# Returns the slot index used, or -1 if full or not allowed here.
func add_item(item: ItemData) -> int:
	if not can_place(item):
		return -1
	var i := first_empty()
	if i == -1:
		return -1
	set_slot(i, item)
	return i

func has_item(item: ItemData) -> bool:
	return slots.has(item)

func remove_item(item: ItemData) -> bool:
	var i := slots.find(item)
	if i == -1:
		return false
	set_slot(i, null)
	return true

func transfer(from_index: int, to: Inventory, to_index: int) -> bool:
	var src := slots[from_index]
	if src == null:
		return false
	if self == to and from_index == to_index:
		return false
	if not to.can_place(src):
		return false
	var dst := to.slots[to_index]
	if dst != null and not can_place(dst):
		return false # the swap would put something illegal back here
	to.set_slot(to_index, src)
	set_slot(from_index, dst)
	return true

func free_slots() -> int:
	var n := 0
	for s in slots:
		if s == null:
			n += 1
	return n
