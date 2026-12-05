extends Control

const COLUMNS := 6

@onready var grid: GridContainer = %Grid
@onready var equip_left: VBoxContainer = %EquipLeft
@onready var equip_right: VBoxContainer = %EquipRight
@onready var name_label: Label = %NameLabel
@onready var desc_label: RichTextLabel = %DescLabel
@onready var close_button: Button = %CloseButton
@onready var discard_button: Button = %DiscardButton

var _discard_armed := false
var _slots: Array[InventorySlot] = []
var _selected: InventorySlot = null

func _ready() -> void:
	grid.columns = COLUMNS
	for i in PlayerInventory.bag.slot_size():
		_add_slot(grid, PlayerInventory.bag, i)
	for i in PlayerInventory.equipment.slot_size():
		var parent: VBoxContainer = equip_left if i < 3 else equip_right
		_add_slot(parent, PlayerInventory.equipment, i)
	PlayerInventory.bag.slot_changed.connect(_on_inventory_changed)
	PlayerInventory.equipment.slot_changed.connect(_on_inventory_changed)
	close_button.pressed.connect(close)
	discard_button.pressed.connect(_on_discard_pressed)
	_update_info()
	visible = false

func _add_slot(parent: Control, inv: Inventory, index: int) -> void:
	var slot := InventorySlot.new()
	slot.bind(inv, index)
	slot.tapped.connect(handle_slot_tap)
	parent.add_child(slot)
	_slots.append(slot)

func _on_inventory_changed(_index: int) -> void:
	for s in _slots:
		s.refresh()
	_update_info()

func handle_slot_tap(slot: InventorySlot) -> void:
	if _selected == null:
		if slot.item != null:
			_select(slot)
		return
	if slot == _selected:
		_clear_selection()
		return
	var src := _selected
	if src.inventory.transfer(src.index, slot.inventory, slot.index):
		_clear_selection()
	else:
		slot.flash_invalid()

func _select(slot: InventorySlot) -> void:
	_selected = slot
	slot.set_selected(true)
	_update_info()

func _clear_selection() -> void:
	if _selected:
		_selected.set_selected(false)
		_selected = null
	_update_info()

func _update_info() -> void:
	if _selected and _selected.item == null: # selected item was removed
		_selected.set_selected(false)
		_selected = null
	var item: ItemData = _selected.item if _selected else null
	name_label.text = item.display_name if item else ""
	desc_label.text = item.description if item else ""
	discard_button.visible = item != null and item.discardable
	_set_discard_armed(false)

func _set_discard_armed(value: bool) -> void:
	_discard_armed = value
	discard_button.text = "TAP AGAIN TO DISCARD" if value else "DISCARD"

func _on_discard_pressed() -> void:
	if _selected == null or _selected.item == null:
		return
	if not _discard_armed:
		_set_discard_armed(true)
		return
	_selected.inventory.set_slot(_selected.index, null)
	_clear_selection()

func open() -> void:
	visible = true
	UIState.open(&"inventory")

func close() -> void:
	_clear_selection()
	visible = false
	UIState.close(&"inventory")
