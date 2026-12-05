class_name GameHUD
extends Control
# Central container for gameplay HUD elements. Hides everything inside it
# while an overlay (the inventory) is open.
# The OmniToolHUD is not part of this scene for now; it keeps its own visibility logic.

func _ready() -> void:
	visible = not UIState.any_open()
	UIState.overlay_changed.connect(func(_open: bool) -> void: visible = not UIState.any_open())
