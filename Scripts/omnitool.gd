class_name OmniTool
extends Node

enum Power { OFF, BOOTING, ON, SHUTTING_DOWN }

signal fired(rock: Rock) # hook for beam and hit effects later

@export_group("Power")
@export var max_energy := 100.0
@export var power_time := 3.0 # seconds to switch on or off
@export var tool_level := 1

@export_group("Charging (costs no energy)")
@export var min_charge_time := 2.0
@export var max_charge_time := 5.5
@export var hp_for_min_time := 210.0 # a 7 m rock charges in the minimum time
@export var hp_for_max_time := 480.0 # a 16 m rock takes the maximum

@export_group("Energy")
@export var base_cost := 2.5 # shot cost = base_cost + cost_per_hp * rock HP
@export var cost_per_hp := 0.075
@export_range(0.0, 1.0, 0.01) var low_energy_fraction := 0.30 # mining is blocked at or below this
@export_range(0.0, 1.0, 0.01) var min_left_fraction := 0.10 # a shot may not leave less than this

var power := Power.ON
var energy := 100.0
var status_text := "READY"
var _has_space := true 
var blocked := false # true when the aimed rock can't be mined right now

var _charging := false
var _charge := 0.0
var _charge_needed := 0.0
var _target: Rock = null
var _need_release := false
var _power_timer := 0.0

func _ready() -> void:
	energy = max_energy

func _process(delta: float) -> void:
	if power == Power.BOOTING or power == Power.SHUTTING_DOWN:
		_power_timer -= delta
		if _power_timer <= 0.0:
			power = Power.ON if power == Power.BOOTING else Power.OFF

func toggle_power() -> void:
	if power == Power.OFF:
		power = Power.BOOTING
		_power_timer = power_time
	elif power == Power.ON:
		cancel()
		power = Power.SHUTTING_DOWN
		_power_timer = power_time

func recharge() -> void:
	energy = max_energy

func cancel() -> void:
	_charging = false
	_charge = 0.0
	_charge_needed = 0.0
	_target = null

func charge_fraction() -> float:
	return _charge / _charge_needed if _charging and _charge_needed > 0.0 else 0.0

func charge_time(hp: float) -> float:
	var f := clampf(inverse_lerp(hp_for_min_time, hp_for_max_time, hp), 0.0, 1.0)
	return lerpf(min_charge_time, max_charge_time, f)

func shot_cost(hp: float) -> float:
	return base_cost + cost_per_hp * hp

func is_low() -> bool:
	return energy <= max_energy * low_energy_fraction

# Returns "" if a shot at a rock with this HP is allowed at the given energy level.
func block_reason_for(hp: float, at_energy: float) -> String:
	if at_energy <= max_energy * low_energy_fraction:
		return "LOW ENERGY"
	if at_energy - shot_cost(hp) < max_energy * min_left_fraction:
		return "NOT ENOUGH ENERGY"
	return ""

func _block_reason(rock: Rock) -> String:
	if rock == null:
		return ""
	if rock.hardness > tool_level:
		return "TOO HARD"
	var energy_reason := block_reason_for(rock.max_health, energy)
	if energy_reason != "":
		return energy_reason
	if not _has_space:
		return "BAG FULL"
	return ""

func _power_status() -> String:
	match power:
		Power.OFF:
			return "OFF"
		Power.BOOTING:
			return "STARTING %d" % ceili(_power_timer)
		Power.SHUTTING_DOWN:
			return "SHUTTING DOWN %d" % ceili(_power_timer)
	return "READY"

# Called every physics frame by the Miner while the OmniTool is held.
func process_mining(delta: float, rock: Rock, trigger: bool, has_space := true) -> void:
	_has_space = has_space
	if not trigger:
		_need_release = false
	if power != Power.ON:
		cancel()
		blocked = rock != null
		status_text = _power_status()
		return

	# Releasing the button or aiming at another rock drops the charge. It costs nothing.
	if _charging and (not trigger or rock != _target):
		cancel()

	if not _charging:
		var reason := _block_reason(rock)
		blocked = rock != null and reason != ""
		if rock == null and is_low():
			status_text = "LOW ENERGY"
		elif reason != "":
			status_text = reason
		elif rock != null:
			status_text = "READY  -%d%%" % roundi(shot_cost(rock.max_health) / max_energy * 100.0)
		else:
			status_text = "READY"
		if reason != "" or rock == null or not trigger or _need_release:
			return
		_charging = true
		_target = rock
		_charge = 0.0
		_charge_needed = charge_time(rock.max_health)

	blocked = false
	status_text = "CHARGING"
	_charge += delta
	if _charge >= _charge_needed:
		_fire(rock)

func _fire(rock: Rock) -> void:
	if _block_reason(rock) != "":
		cancel() # energy changed while charging: nothing is spent
		return
	energy = maxf(energy - shot_cost(rock.max_health), 0.0)
	cancel()
	_need_release = true # must release the button before charging again
	rock.take_damage(rock.health, tool_level) # one hit, always lethal
	fired.emit(rock)
