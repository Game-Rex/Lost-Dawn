class_name Miner
extends Node

@export var camera: Camera3D
@export var reach := 6.0

var target: Rock = null
var _controls: Node

func _enter_tree() -> void:
	add_to_group(GameConst.GROUP_MINER)

func _ready() -> void:
	_controls = get_tree().get_first_node_in_group(GameConst.GROUP_TOUCH_CONTROLS)
	if camera == null:
		push_warning("Miner: assign the Camera export; mining is disabled.")
	if _controls == null:
		push_warning("Miner: no node in group '%s'; the mine button is disabled." % GameConst.GROUP_TOUCH_CONTROLS)

func _holding_omnitool() -> bool:
	var item := PlayerInventory.get_active_item()
	return item != null and item.id == GameConst.ITEM_OMNITOOL

func _physics_process(delta: float) -> void:
	var omni := PlayerState.omnitool
	if not _holding_omnitool():
		target = null
		omni.cancel()
		return
	var found := _find_target()
	if found and not found.destroyed.is_connected(_on_destroyed):
		found.destroyed.connect(_on_destroyed)
	target = found
	var trigger: bool = _controls != null and _controls.mine_held
	var has_space := target == null or PlayerInventory.can_add(target.contents)
	omni.process_mining(delta, target, trigger, has_space)

func _find_target() -> Rock:
	if camera == null:
		return null
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to, GameConst.MASK_MINABLE)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit["collider"] as Rock

func _on_destroyed(_rock: Rock, drops: Array[ItemData]) -> void:
	if not PlayerInventory.give(drops):
		push_warning("Miner: loot did not fit even though space was checked.")
