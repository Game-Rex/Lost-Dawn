class_name EquipmentHUD
extends Control
# Panel for equipment-related HUD rows (oxygen and suit energy for now).
# Shown only while the space suit is equipped. New equipment rows go inside this panel.

func _ready() -> void:
	PlayerInventory.equipment.slot_changed.connect(func(_i: int) -> void: _refresh())
	_refresh()

func _refresh() -> void:
	visible = PlayerState.suit_equipped
