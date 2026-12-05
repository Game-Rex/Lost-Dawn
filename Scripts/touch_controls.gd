extends Control

const JOY_RADIUS := 110.0
const KNOB_SIZE := 90.0

@export var look_sensitivity := 0.004
@export var jump_button: Control # a node with touch_button.gd
@export var mine_button: Control # a node with touch_button.gd
@export var joystick_base: Texture2D # optional art, circles are drawn if empty
@export var joystick_knob: Texture2D

var move_vector := Vector2.ZERO
var look_delta := Vector2.ZERO
var jump_pressed := false
var mine_held := false

var _joy_id := -1
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _look_id := -1

func _enter_tree() -> void:
	add_to_group(GameConst.GROUP_TOUCH_CONTROLS)

func _ready() -> void:
	UIState.overlay_changed.connect(_on_overlay_changed)
	if jump_button:
		jump_button.touch_down.connect(_on_jump_down)
	if mine_button:
		mine_button.touch_down.connect(_on_mine_down)
		mine_button.touch_up.connect(_on_mine_up)

func _on_jump_down() -> void:
	jump_pressed = true

func _on_mine_down() -> void:
	mine_held = true

func _on_mine_up() -> void:
	mine_held = false

func _on_overlay_changed(is_open: bool) -> void:
	if is_open:
		reset()

func _is_blocked(pos: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group(GameConst.GROUP_TOUCH_BLOCKER):
		if node.has_method("blocks_point"):
			if node.blocks_point(pos):
				return true
		else:
			var c := node as Control
			if c and c.is_visible_in_tree() and c.get_global_rect().has_point(pos):
				return true
	return false

func _input(event: InputEvent) -> void:
	var half := get_viewport_rect().size.x / 2.0
	if event is InputEventScreenTouch:
		if event.pressed:
			if _is_blocked(event.position):
				return
			if event.position.x < half and _joy_id == -1:
				_joy_id = event.index
				_joy_origin = event.position
				_joy_pos = event.position
			elif event.position.x >= half and _look_id == -1:
				_look_id = event.index
		else:
			if event.index == _joy_id:
				_joy_id = -1
				move_vector = Vector2.ZERO
			elif event.index == _look_id:
				_look_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _joy_id:
			var offset: Vector2 = (event.position - _joy_origin).limit_length(JOY_RADIUS)
			_joy_pos = _joy_origin + offset
			move_vector = offset / JOY_RADIUS
		elif event.index == _look_id:
			look_delta += event.relative * look_sensitivity
		queue_redraw()

func consume_look() -> Vector2:
	var d := look_delta
	look_delta = Vector2.ZERO
	return d

func consume_jump() -> bool:
	var j := jump_pressed
	jump_pressed = false
	return j

func reset() -> void:
	_joy_id = -1
	_look_id = -1
	move_vector = Vector2.ZERO
	look_delta = Vector2.ZERO
	jump_pressed = false
	mine_held = false
	queue_redraw()

func _draw() -> void:
	if _joy_id == -1:
		return
	var half_base := Vector2.ONE * JOY_RADIUS
	if joystick_base:
		draw_texture_rect(joystick_base, Rect2(_joy_origin - half_base, half_base * 1.8), false)
	else:
		draw_circle(_joy_origin, JOY_RADIUS, Color(1, 1, 1, 0.15))
	var half_knob := Vector2.ONE * KNOB_SIZE * 0.4
	if joystick_knob:
		draw_texture_rect(joystick_knob, Rect2(_joy_pos - half_knob, half_knob * 1.8), false)
	else:
		draw_circle(_joy_pos, KNOB_SIZE * 0.4, Color(1, 1, 1, 0.4))
