@tool
extends Node3D

@export_range(20.0, 200.0, 1.0) var size := 70.0:
	set(v):
		size = v
		_queue_rebuild()
@export_range(8, 160, 1) var resolution := 70:
	set(v):
		resolution = v
		_queue_rebuild()
@export_range(0.0, 0.2, 0.005) var slope_strength := 0.04: # rise per meter
	set(v):
		slope_strength = v
		_queue_rebuild()
@export_range(0.0, 360.0, 1.0) var slope_direction := 30.0: # uphill direction, degrees
	set(v):
		slope_direction = v
		_queue_rebuild()
@export_range(0.0, 3.0, 0.05) var noise_amplitude := 0.6:
	set(v):
		noise_amplitude = v
		_queue_rebuild()
@export_range(2.0, 60.0, 0.5) var noise_scale := 14.0: # meters per feature
	set(v):
		noise_scale = v
		_queue_rebuild()
@export var seed_value := 1:
	set(v):
		seed_value = v
		_queue_rebuild()
@export var floor_clearance := 0.05: # lowest visible ground sits this far above Y = 0
	set(v):
		floor_clearance = v
		_queue_rebuild()
@export var pit_radius := 34.0: # crater radius plus margin; lift is fitted inside this
	set(v):
		pit_radius = v
		_queue_rebuild()
@export var ground_material: Material:
	set(v):
		ground_material = v
		_queue_rebuild()

var _noise := FastNoiseLite.new()
var _lift := 0.0
var _queued := false

func _ready() -> void:
	_rebuild()

func _queue_rebuild() -> void:
	if not is_inside_tree() or _queued:
		return
	_queued = true
	_rebuild.call_deferred()

func _raw_height(x: float, z: float) -> float:
	var dir := Vector2.from_angle(deg_to_rad(slope_direction))
	var tilt := (x * dir.x + z * dir.y) * slope_strength
	return tilt + _noise.get_noise_2d(x, z) * noise_amplitude

# Node-local coordinates (same as world if this node sits at the origin).
func height_at(x: float, z: float) -> float:
	return _raw_height(x, z) + _lift

func _normal_at(x: float, z: float, e: float) -> Vector3:
	var dx := height_at(x - e, z) - height_at(x + e, z)
	var dz := height_at(x, z - e) - height_at(x, z + e)
	return Vector3(dx, 2.0 * e, dz).normalized()

func _clear() -> void:
	for c in get_children():
		if str(c.name).begins_with("Generated"):
			remove_child(c)
			c.queue_free()

func _rebuild() -> void:
	_queued = false
	_clear()

	_noise.seed = seed_value
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 3
	_noise.fractal_gain = 0.4
	_noise.frequency = 1.0 / maxf(noise_scale, 0.1)

	var n := resolution
	var w := n + 1
	var half := size * 0.5
	var step := size / n

	# 1) sample heights, find the lowest point inside the pit area
	var heights := PackedFloat32Array()
	heights.resize(w * w)
	var min_h := INF
	for j in w:
		for i in w:
			var x := -half + i * step
			var z := -half + j * step
			var h := _raw_height(x, z)
			heights[j * w + i] = h
			if Vector2(x, z).length() <= pit_radius:
				min_h = minf(min_h, h)
	if is_inf(min_h):
		min_h = 0.0
	_lift = floor_clearance - min_h
	for k in heights.size():
		heights[k] += _lift

	# 2) mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in w:
		for i in w:
			var x := -half + i * step
			var z := -half + j * step
			st.set_normal(_normal_at(x, z, step))
			st.set_uv(Vector2(float(i) / n, float(j) / n))
			st.add_vertex(Vector3(x, heights[j * w + i], z))
	for j in n:
		for i in n:
			var a := j * w + i
			var b := a + 1
			var c := a + w
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "GeneratedMesh"
	mi.mesh = mesh
	if ground_material:
		mi.material_override = ground_material
	add_child(mi)

	# 3) collision from the same height array
	var shape := HeightMapShape3D.new()
	shape.map_width = w
	shape.map_depth = w
	shape.map_data = heights
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3(step, 1.0, step)
	var body := StaticBody3D.new()
	body.name = "GeneratedBody"
	body.add_child(col)
	add_child(body)
