class_name Hotbar
extends HBoxContainer

signal slot_tapped(slot: InventorySlot)

const SLOT_SIZE := Vector2(60, 60)

var _slots: Array[InventorySlot] = []

func _ready() -> void:
	add_to_group(GameConst.GROUP_TOUCH_BLOCKER)
	for i in PlayerInventory.hotbar.slot_size():
		var slot := InventorySlot.new()
		slot.custom_minimum_size = SLOT_SIZE
		slot.bind(PlayerInventory.hotbar, i)
		slot.use_mouse = false
		slot.tapped.connect(_on_tapped)
		add_child(slot)
		_slots.append(slot)
	PlayerInventory.hotbar.slot_changed.connect(_on_changed)
	PlayerInventory.active_hotbar_changed.connect(_on_changed)
	_refresh()

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if not is_visible_in_tree():
		return
	for slot in _slots:
		if slot.get_global_rect().has_point(event.position):
			slot_tapped.emit(slot)
			return

func _on_tapped(slot: InventorySlot) -> void:
	slot_tapped.emit(slot)

func _on_changed(_index: int) -> void:
	_refresh()

func _refresh() -> void:
	for i in _slots.size():
		_slots[i].refresh()
		_slots[i].set_active(i == PlayerInventory.active_hotbar)
