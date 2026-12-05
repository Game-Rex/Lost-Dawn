class_name TouchButton
extends Control
# Raw-touch button: works with any finger, even while the other thumb is on the joystick.
# Attach it to any Control you already skinned (TextureRect, TextureButton, Panel, Button...).
# It forces Mouse Filter to Ignore so the same tap is never handled twice.

signal touch_down
signal touch_up

@export var circular := true # circle hit area (jump, mine, bag) or the control's rectangle
@export var hit_scale := 1.2 # how forgiving the touch area is
@export var idle_alpha := 0.7
@export var pressed_alpha := 1.0
@export var blocks_touch := true # stops the joystick and look from starting under this button

var held := false

var _finger := -1

func _enter_tree() -> void:
	if blocks_touch:
		add_to_group(GameConst.GROUP_TOUCH_BLOCKER)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = idle_alpha
	UIState.overlay_changed.connect(_on_overlay_changed)

func _hit(pos: Vector2) -> bool:
	var r := get_global_rect()
	if circular:
		return pos.distance_to(r.get_center()) <= maxf(r.size.x, r.size.y) * 0.5 * hit_scale
	return Rect2(r.get_center() - r.size * hit_scale * 0.5, r.size * hit_scale).has_point(pos)

# Used by TouchControls so the joystick and look never start under this button.
func blocks_point(pos: Vector2) -> bool:
	return is_visible_in_tree() and _hit(pos)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger == -1 and is_visible_in_tree() and _hit(event.position):
				_finger = event.index
				_set_held(true)
		elif event.index == _finger:
			_finger = -1
			_set_held(false)

func reset() -> void:
	_finger = -1
	if held:
		_set_held(false)

func _set_held(value: bool) -> void:
	held = value
	modulate.a = pressed_alpha if value else idle_alpha
	if value:
		touch_down.emit()
	else:
		touch_up.emit()

func _on_overlay_changed(is_open: bool) -> void:
	if is_open:
		reset()
