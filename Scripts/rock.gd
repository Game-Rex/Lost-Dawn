@tool
class_name Rock
extends StaticBody3D

signal damaged(health_fraction: float)
signal destroyed(rock: Rock, drops: Array[ItemData])

const RINGS := 20 # vertical slices, keep a multiple of 5
const STUMP_RINGS := 4 # bottom 20% of the height = the stump left after mining
const SKIRT := 0.5 # extra rock buried under the base so no gaps show on slopes

@export_group("Shape")
@export var seed_value := 1:
	set(v):
		seed_value = v
		_queue_rebuild()
@export_range(2.0, 20.0, 0.1) var height := 7.0:
	set(v):
		height = v
		_queue_rebuild()
@export_range(0.15, 0.8, 0.01) var width_ratio := 0.38: # base width as a fraction of height
	set(v):
		width_ratio = v
		_queue_rebuild()
@export_range(0.05, 0.4, 0.01) var top_ratio := 0.14: # top width compared to the base
	set(v):
		top_ratio = v
		_queue_rebuild()
@export_range(1.0, 3.0, 0.05) var taper := 1.7: # 1 = straight cone, higher = flares out at the base
	set(v):
		taper = v
		_queue_rebuild()
@export_range(0.0, 0.5, 0.01) var roughness := 0.22:
	set(v):
		roughness = v
		_queue_rebuild()
@export_range(0.0, 0.25, 0.01) var lean := 0.07: # how far the top may lean, as a fraction of height
	set(v):
		lean = v
		_queue_rebuild()
@export_range(0, 10, 1) var ledge_count := 5:
	set(v):
		ledge_count = v
		_queue_rebuild()
@export_range(0.0, 0.4, 0.01) var ledge_strength := 0.18:
	set(v):
		ledge_strength = v
		_queue_rebuild()
@export_range(6, 16, 1) var sides := 10:
	set(v):
		sides = v
		_queue_rebuild()

@export_group("Gameplay")
@export var loot_table: LootTable
@export var contents_override: Array[ItemData] = []
@export var base_health := 30.0
@export var hardness := 1 # minimum tool level needed to break it

var contents: Array[ItemData] = []
var health := 0.0
var max_health := 0.0
var depleted := false

var _queued := false

@onready var _stump_mesh: MeshInstance3D = $Stump
@onready var _top_mesh: MeshInstance3D = $Top
@onready var _stump_collision: CollisionShape3D = $StumpCollision
@onready var _top_collision: CollisionShape3D = $TopCollision

func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		return
	set_collision_layer_value(GameConst.LAYER_MINABLE, true) # layer 2 = minable, for the Omnitool's aim ray
	add_to_group(GameConst.GROUP_MINABLE)
	_roll_contents()
	max_health = base_health * height
	health = max_health

func _queue_rebuild() -> void:
	if not is_node_ready() or _queued:
		return
	_queued = true
	_rebuild.call_deferred()

func _roll_contents() -> void:
	if not contents_override.is_empty():
		contents.assign(contents_override)
	elif loot_table:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value * 7919 + 13
		contents = loot_table.roll(rng)

func take_damage(amount: float, tool_level := 1) -> bool:
	if depleted or tool_level < hardness:
		return false
	health -= amount
	damaged.emit(clampf(health / max_health, 0.0, 1.0))
	if health <= 0.0:
		_deplete()
	return true

func _deplete() -> void:
	depleted = true
	set_collision_layer_value(GameConst.LAYER_MINABLE, false) # no longer a mining target
	remove_from_group(GameConst.GROUP_MINABLE)
	_top_mesh.queue_free()
	_top_collision.queue_free()
	destroyed.emit(self, contents)

func _new_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1) # flat shading
	return st

func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()

func _center(ring: PackedVector3Array) -> Vector3:
	var c := Vector3.ZERO
	for p in ring:
		c += p
	return c / ring.size()

func _band(st: SurfaceTool, rings: Array[PackedVector3Array], from_j: int, to_j: int) -> void:
	for j in range(from_j, to_j):
		var lo := rings[j]
		var hi := rings[j + 1]
		for i in sides:
			var i2 := (i + 1) % sides
			st.add_vertex(lo[i])
			st.add_vertex(hi[i2])
			st.add_vertex(hi[i])
			st.add_vertex(lo[i])
			st.add_vertex(lo[i2])
			st.add_vertex(hi[i2])

func _cap_up(st: SurfaceTool, ring: PackedVector3Array, apex: Vector3) -> void:
	for i in sides:
		st.add_vertex(apex)
		st.add_vertex(ring[i])
		st.add_vertex(ring[(i + 1) % sides])

func _rebuild() -> void:
	_queued = false
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var aspect := rng.randf_range(0.75, 1.3) # makes the footprint oval
	var lean_vec := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, lean) * height
	var twist := rng.randf_range(-0.5, 0.5)
	var phase := rng.randf() * TAU

	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 3
	noise.frequency = 0.35

	var base_width := height * width_ratio
	var rings: Array[PackedVector3Array] = []
	for j in RINGS + 2:
		var t := clampf(float(j - 1) / RINGS, 0.0, 1.0) # j = 0 is the buried skirt ring
		var y := -SKIRT if j == 0 else t * height
		var w := lerpf(top_ratio, 1.0, pow(1.0 - t, taper))
		w *= 1.0 + ledge_strength * (0.5 - fposmod(t * ledge_count + 0.5, 1.0))
		var radius := 0.5 * base_width * w
		var center := lean_vec * t * t
		var ring := PackedVector3Array()
		for i in sides:
			var a := phase + TAU * i / sides + twist * t
			var px := cos(a) * radius * aspect
			var pz := sin(a) * radius / aspect
			var k := 1.0 + noise.get_noise_3d(px, y * 0.8, pz) * roughness * 2.0
			k *= 1.0 + rng.randf_range(-0.07, 0.07) # chipped, uneven facets
			ring.append(Vector3(center.x + px * k, y, center.y + pz * k))
		rings.append(ring)

	var split := 1 + STUMP_RINGS # ring at 20% height
	var last := RINGS + 1

	var st_stump := _new_surface()
	_band(st_stump, rings, 0, split)
	var broken := _center(rings[split]) + Vector3(0.0, rng.randf_range(-0.02, 0.05) * height, 0.0)
	_cap_up(st_stump, rings[split], broken) # jagged top of the stump, hidden until the top is mined
	var stump_mesh := _finish(st_stump)

	var st_top := _new_surface()
	_band(st_top, rings, split, last)
	var tip_w := 0.5 * base_width * top_ratio
	var tip := _center(rings[last]) + Vector3(rng.randf_range(-0.3, 0.3) * tip_w, rng.randf_range(0.02, 0.07) * height, rng.randf_range(-0.3, 0.3) * tip_w)
	_cap_up(st_top, rings[last], tip)
	var top_mesh := _finish(st_top)

	_stump_mesh.mesh = stump_mesh
	_top_mesh.mesh = top_mesh
	_stump_collision.shape = stump_mesh.create_convex_shape(true, false)
	_top_collision.shape = top_mesh.create_convex_shape(true, false)
