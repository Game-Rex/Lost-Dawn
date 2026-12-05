extends CharacterBody3D

const MIN_PITCH := -1.4
const MAX_PITCH := 1.4
const KILL_Y := -30.0 # falling below this counts as leaving the world

@export var speed := 6.0
@export var acceleration := 40.0
@export var air_acceleration := 12.0
@export var gravity := 20.0
@export var jump_velocity := 7.5
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12

@onready var pivot: Node3D = $CameraPivot

var controls: Node
var _coyote := 0.0
var _buffer := 0.0
var _fallback_spawn := Vector3.ZERO

func _enter_tree() -> void:
	add_to_group(GameConst.GROUP_PLAYER)

func _ready() -> void:
	controls = get_tree().get_first_node_in_group(GameConst.GROUP_TOUCH_CONTROLS)
	if controls == null:
		push_warning("Player: no node in group '%s'; movement, look and jump are disabled." % GameConst.GROUP_TOUCH_CONTROLS)
	_fallback_spawn = global_position
	PlayerState.health.died.connect(_on_died)

func _on_died(_source: StringName) -> void:
	respawn()

func teleport_to_spawn() -> void:
	var spawn := get_tree().get_first_node_in_group(GameConst.GROUP_SPAWN_POINT) as Node3D
	global_position = spawn.global_position if spawn else _fallback_spawn
	velocity = Vector3.ZERO
	pivot.rotation = Vector3.ZERO

func respawn() -> void:
	teleport_to_spawn()
	PlayerState.health.revive()

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	var want_jump := false
	if controls:
		var look: Vector2 = controls.consume_look()
		pivot.rotation.y -= look.x
		pivot.rotation.x = clampf(pivot.rotation.x - look.y, MIN_PITCH, MAX_PITCH)
		input = controls.move_vector
		want_jump = controls.consume_jump()

	var dir := Basis(Vector3.UP, pivot.rotation.y) * Vector3(input.x, 0.0, input.y)
	var target := Vector2(dir.x, dir.z) * speed
	var accel := acceleration if is_on_floor() else air_acceleration
	var horiz := Vector2(velocity.x, velocity.z).move_toward(target, accel * delta)
	velocity.x = horiz.x
	velocity.z = horiz.y

	if is_on_floor():
		_coyote = coyote_time
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		velocity.y -= gravity * delta

	_buffer = jump_buffer_time if want_jump else maxf(_buffer - delta, 0.0)
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = jump_velocity
		_buffer = 0.0
		_coyote = 0.0

	move_and_slide()

	if global_position.y < KILL_Y:
		PlayerState.health.kill(&"fell_out_of_world")
