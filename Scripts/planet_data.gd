class_name PlanetData
extends Resource

@export var planet_id: StringName = &"planet_1"
@export var day_seconds := 840.0
@export var night_seconds := 600.0

@export_group("Noon")
@export var sun_color_noon := Color("ffb07a")
@export var sun_energy_noon := 1.0
@export var ambient_color_noon := Color("615f7c")
@export var ambient_energy_noon := 0.8
@export var ambient_sky_contribution_noon := 1.0
@export var fog_color_noon := Color("9a5a6a")
@export var fog_density_noon := 0.01
@export var sky_energy_noon := 2.0
@export var fog_sky_affect_noon := 0.3

@export_group("Dawn / dusk")
@export var sun_color_horizon := Color(1.0, 0.45, 0.25)
@export var fog_color_twilight := Color(0.6, 0.35, 0.4)

@export_group("Night")
@export var ambient_color_night := Color("4a5f8f")
@export var ambient_energy_night := 1.0
@export var ambient_sky_contribution_night := 0.0
@export var fog_color_night := Color("1a2433")
@export var fog_density_night := 0.06
@export var sky_energy_night := 0.1
@export var fog_sky_affect_night := 1.0

func cycle_seconds() -> float:
	return day_seconds + night_seconds
