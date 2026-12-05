@tool
extends CSGCombiner3D
# Single source of truth for the crater's dimensions.

@export var block: CSGBox3D
@export var pit: CSGCylinder3D
@export var ground: Node3D # GroundTerrain
@export var wall: Node3D # CraterWall

@export_group("Crater")
@export var pit_radius := 70.0 # radius of the CSG pit, the hidden backstop behind the generated wall
@export var plateau_height := 50.0 # height of the surrounding high ground above the crater floor

@export_group("Derived fits")
@export var wall_clearance := 1.0 # gap between the generated wall's outermost bulge and the CSG wall
@export var ground_margin := 10.0 # how far the ground patch extends past the pit
@export var ground_lift_margin := 4.0 # extra radius used when lifting the ground above the CSG floor
@export var apply_now := false:
	set(v):
		apply_now = false
		_apply(true)

func _enter_tree() -> void:
	_apply(false)

func _apply(rebuild: bool) -> void:
	if block == null or pit == null:
		return
	block.size.y = plateau_height + 10.0
	block.position.y = (plateau_height - 10.0) * 0.5
	pit.radius = pit_radius
	pit.height = plateau_height + 10.0
	pit.position.y = (plateau_height + 10.0) * 0.5
	if wall:
		wall.csg_pit_radius = pit_radius
		wall.radius = pit_radius - wall.amplitude - wall_clearance
		wall.height = plateau_height + 2.0
	if ground:
		ground.size = (pit_radius + ground_margin) * 2.0
		ground.pit_radius = pit_radius + ground_lift_margin
	if rebuild and Engine.is_editor_hint() and wall and wall.is_node_ready():
		wall.rebuild_now = true
