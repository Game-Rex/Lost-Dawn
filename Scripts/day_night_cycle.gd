class_name DayNightCycle
extends Node

# The sun moves about 0.2 degrees per second, so 10 updates a second looks identical.
const UPDATE_INTERVAL := 0.1

@export var sun: DirectionalLight3D
@export var world_env: WorldEnvironment

var _ok := false
var _env: Environment
var _sun_noon_pos: Vector3
var _sun_east: Vector3
var _since_update := UPDATE_INTERVAL # forces an update on the first frame

func _ready() -> void:
	if sun == null or world_env == null or world_env.environment == null:
		push_warning("DayNightCycle: assign sun and world_env")
		return
	_env = world_env.environment
	# Only the sun's direction comes from the scene (it is the noon position)
	var sp := sun.global_transform.basis.z.normalized()
	sp.y = maxf(sp.y, 0.1)
	_sun_noon_pos = sp.normalized()
	var h := Vector3(_sun_noon_pos.x, 0.0, _sun_noon_pos.z)
	if h.length() < 0.001:
		h = Vector3.FORWARD
	_sun_east = Vector3.UP.cross(h.normalized())
	_env.fog_enabled = true
	_ok = true

func _process(delta: float) -> void:
	var p := GameClock.planet
	if not _ok or p == null:
		return

	# Full rate while the debug clock is sped up, so fast-forwarding stays smooth.
	var interval := UPDATE_INTERVAL if GameClock.time_scale <= 1.0 else 0.0
	_since_update += delta
	if _since_update < interval:
		return
	_since_update = 0.0

	var a: float
	if GameClock.is_day():
		a = PI * (GameClock.planet_time / p.day_seconds)
	else:
		a = PI + PI * ((GameClock.planet_time - p.day_seconds) / p.night_seconds)

	var pos := _sun_east * cos(a) + _sun_noon_pos * sin(a)
	var up := Vector3.UP if absf(pos.y) < 0.99 else Vector3.FORWARD
	sun.global_transform.basis = Basis.looking_at(-pos, up)

	var height := sin(a)
	var level := smoothstep(-0.2, 0.35, height)     # 0 night .. 1 noon
	var sun_level := smoothstep(0.0, 0.3, height)
	var twilight := sin(level * PI)

	sun.light_energy = p.sun_energy_noon * sun_level
	sun.visible = sun_level > 0.001
	sun.light_color = p.sun_color_horizon.lerp(p.sun_color_noon, smoothstep(0.0, 0.5, height))

	_env.ambient_light_color = p.ambient_color_night.lerp(p.ambient_color_noon, level)
	_env.ambient_light_energy = lerpf(p.ambient_energy_night, p.ambient_energy_noon, level)
	_env.ambient_light_sky_contribution = lerpf(
		p.ambient_sky_contribution_night, p.ambient_sky_contribution_noon, level)
	_env.fog_light_color = p.fog_color_night.lerp(p.fog_color_noon, level).lerp(p.fog_color_twilight, twilight * 0.5)
	_env.fog_density = lerpf(p.fog_density_night, p.fog_density_noon, level)
	_env.background_energy_multiplier = lerpf(p.sky_energy_night, p.sky_energy_noon, level)
	_env.fog_sky_affect = lerpf(p.fog_sky_affect_night, p.fog_sky_affect_noon, level)
