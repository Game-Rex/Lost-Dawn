extends CanvasLayer

@onready var inventory_screen: Control = $InventoryScreen
@onready var inventory_button: Control = $InventoryButton # a node with touch_button.gd
@onready var hotbar: Hotbar = $Hotbar

func _ready() -> void:
	inventory_button.touch_down.connect(inventory_screen.open)
	hotbar.slot_tapped.connect(_on_hotbar_tapped)

func _on_hotbar_tapped(slot: InventorySlot) -> void:
	if inventory_screen.visible:
		inventory_screen.handle_slot_tap(slot)
	else:
		PlayerInventory.set_active_hotbar(slot.index)
