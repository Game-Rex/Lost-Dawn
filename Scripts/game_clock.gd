extends Node

signal day_started(day: int)
signal night_started(day: int)

var planet: PlanetData
var total_elapsed := 0.0   # seconds since crash, all planets, never resets
var planet_time := 0.0     # seconds into current cycle, 0 = dawn
var planet_day := 1
var time_scale := 1.0      # debug only

var _was_day := true

func _ready() -> void:
	if planet == null:
		set_planet(PlanetData.new())

func set_planet(p: PlanetData) -> void:
	# Revisit behavior undecided: for now a new planet starts at Day 1, dawn.
	planet = p
	planet_time = 0.0
	planet_day = 1
	_was_day = true

func _process(delta: float) -> void:
	if planet == null:
		return
	var dt := delta * time_scale
	total_elapsed += dt
	planet_time += dt
	var cycle := planet.cycle_seconds()
	if planet_time >= cycle:
		planet_time = fmod(planet_time, cycle)
		planet_day += 1
	var day_now := is_day()
	if day_now != _was_day:
		_was_day = day_now
		if day_now:
			day_started.emit(planet_day)
		else:
			night_started.emit(planet_day)

func is_day() -> bool:
	return planet_time < planet.day_seconds

func set_planet_time(seconds: float) -> void:
	planet_time = clampf(seconds, 0.0, planet.cycle_seconds() - 0.01)
