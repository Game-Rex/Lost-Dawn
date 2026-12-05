@tool
extends Control

@export var color := Color(1, 1, 1, 0.9)
@export var target_color := Color(1.0, 0.75, 0.25, 1.0)
@export var blocked_color := Color(1.0, 0.3, 0.3, 1.0)
@export var charge_color := Color(0.4, 0.9, 1.0, 1.0)
@export var outline_color := Color(0, 0, 0, 0.5)
@export var dot_radius := 2.5
@export var gap := 7.0
@export var tick_length := 7.0
@export var thickness := 2.0

var _miner: Node
var _on_target := false
var _blocked := false
var _progress := 0.0

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _miner == null:
		_miner = get_tree().get_first_node_in_group(GameConst.GROUP_MINER)
		if _miner == null:
			return
	var omni := PlayerState.omnitool
	var on_target: bool = _miner.target != null
	var blocked := on_target and omni.blocked
	var progress := omni.charge_fraction()
	if on_target != _on_target or blocked != _blocked or not is_equal_approx(progress, _progress):
		_on_target = on_target
		_blocked = blocked
		_progress = progress
		queue_redraw()

func _draw() -> void:
	var c := size / 2.0
	var col := color
	if _blocked:
		col = blocked_color
	elif _on_target:
		col = target_color
	draw_circle(c, dot_radius + 1.0, outline_color)
	draw_circle(c, dot_radius, col)
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var a: Vector2 = c + dir * gap
		var b: Vector2 = c + dir * (gap + tick_length)
		draw_line(a, b, outline_color, thickness + 2.0)
		draw_line(a, b, col, thickness)
	if _progress > 0.0:
		draw_arc(c, gap + tick_length + 4.0, -PI / 2.0, -PI / 2.0 + TAU * _progress, 32, charge_color, 3.0)
