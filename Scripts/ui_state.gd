extends Node
# Tracks open full-screen overlays (inventory now; maps and menus later) and applies the pause policy.

signal overlay_changed(is_open: bool)

var _overlays := {} # id -> does it pause the game?

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func open(id: StringName, pause_game := true) -> void:
	_overlays[id] = pause_game
	_apply()

func close(id: StringName) -> void:
	_overlays.erase(id)
	_apply()

func is_open(id: StringName) -> bool:
	return _overlays.has(id)

func any_open() -> bool:
	return not _overlays.is_empty()

func _apply() -> void:
	get_tree().paused = _overlays.values().has(true)
	overlay_changed.emit(any_open())
