@tool
extends Node3D

@export var radius := 66.0
@export var height := 52.0
@export var amplitude := 3.0 # meters in and out around radius
@export var feature_scale := 30.0 # bigger = broader shapes
@export var layer_height := 4.0 # thickness of rock strata
@export var layer_wobble := 1.5 # how wavy the strata edges are
@export var mix_broad := 1.0
@export var mix_layers := 0.8
@export var mix_grooves := 0.6
@export var mix_fine := 0.3
@export var seed_value := 1
@export var segments := 256 # around the circle
@export var rows := 80 # up the wall
@export var csg_pit_radius := 70.0 # only used for a safety warning
@export var wall_material: Material
@export var rebuild_now := false:
	set(v):
		rebuild_now = false
		if is_inside_tree():
			_rebuild.call_deferred()

var _broad := FastNoiseLite.new()
var _strata := FastNoiseLite.new()
var _groove := FastNoiseLite.new()
var _fine := FastNoiseLite.new()

func _ready() -> void:
	_rebuild()

func _setup_noise(n: FastNoiseLite, s: int, scal: float) -> void:
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.frequency = 1.0 / maxf(scal, 0.1)

func _radius_at(theta: float, y: float) -> float:
	var cx := cos(theta) * radius
	var cz := sin(theta) * radius
	var wobble := _broad.get_noise_3d(cx, 100.0, cz) * layer_wobble
	var layer := floorf((y + wobble) / layer_height)
	var broad := _broad.get_noise_3d(cx, y * 0.7, cz)
	var strata := _strata.get_noise_3d(cx, layer * 37.0, cz)
	var groove := _groove.get_noise_3d(cx, y * 0.3, cz)
	var fine := _fine.get_noise_3d(cx, y, cz)
	var total := maxf(mix_broad + mix_layers + mix_grooves + mix_fine, 0.001)
	var n := (broad * mix_broad + strata * mix_layers + groove * mix_grooves + fine * mix_fine) / total
	return radius + clampf(n * amplitude, -amplitude, amplitude)

func _grid_normal(pos: PackedVector3Array, i: int, j: int) -> Vector3:
	var il := (i - 1 + segments) % segments
	var ir := (i + 1) % segments
	var jd := maxi(j - 1, 0)
	var ju := mini(j + 1, rows)
	var t := pos[j * segments + ir] - pos[j * segments + il]
	var u := pos[ju * segments + i] - pos[jd * segments + i]
	return t.cross(u).normalized() # faces the crater center

func _rebuild() -> void:
	for c in get_children():
		if str(c.name).begins_with("Generated"):
			remove_child(c)
			c.queue_free()

	if radius + amplitude + 1.0 > csg_pit_radius:
		push_warning("CraterWall: radius + amplitude + 1 exceeds the CSG pit radius; the CSG wall may show through.")

	_setup_noise(_broad, seed_value, feature_scale)
	_setup_noise(_strata, seed_value + 1, feature_scale * 0.7)
	_setup_noise(_groove, seed_value + 2, feature_scale * 0.25)
	_setup_noise(_fine, seed_value + 3, feature_scale * 0.1)

	var pos := PackedVector3Array()
	pos.resize(segments * (rows + 1))
	for j in rows + 1:
		var y := height * j / rows
		for i in segments:
			var th := TAU * i / segments
			var r := _radius_at(th, y)
			pos[j * segments + i] = Vector3(cos(th) * r, y, sin(th) * r)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows + 1:
		for i in segments:
			st.set_normal(_grid_normal(pos, i, j))
			st.set_uv(Vector2(float(i) / segments, float(j) / rows))
			st.add_vertex(pos[j * segments + i])
	for j in rows:
		for i in segments:
			var i2 := (i + 1) % segments
			var a := j * segments + i
			var b := j * segments + i2
			var c := (j + 1) * segments + i
			var d := (j + 1) * segments + i2
			st.add_index(a)
			st.add_index(c)
			st.add_index(d)
			st.add_index(a)
			st.add_index(d)
			st.add_index(b)
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "GeneratedMesh"
	mi.mesh = mesh
	if wall_material:
		mi.material_override = wall_material
	add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	var body := StaticBody3D.new()
	body.name = "GeneratedBody"
	body.add_child(col)
	add_child(body)
