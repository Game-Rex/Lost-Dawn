class_name Health
extends RefCounted
# The player's health. A plain data object like SurvivalStat: no node, no scene tree.

signal changed(current: float, maximum: float)
signal damaged(amount: float, source: StringName)
signal died(source: StringName)

var max_health: float
var current: float
var dead := false

func _init(p_max := 100.0) -> void:
	max_health = p_max
	current = p_max

func fraction() -> float:
	return current / max_health if max_health > 0.0 else 0.0

func damage(amount: float, source: StringName = &"unknown") -> void:
	if dead or amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	damaged.emit(amount, source)
	changed.emit(current, max_health)
	if current <= 0.0:
		dead = true
		died.emit(source)

func kill(source: StringName = &"unknown") -> void:
	damage(current, source)

func heal(amount: float) -> void:
	if dead or amount <= 0.0:
		return
	current = minf(current + amount, max_health)
	changed.emit(current, max_health)

func revive() -> void:
	dead = false
	current = max_health
	changed.emit(current, max_health)
