class_name SurvivalStat
extends RefCounted

signal changed(value: float, maximum: float)
signal depleted
signal restored

var id: StringName
var max_value: float
var value: float
var per_hour: float # drain per survival hour

func _init(p_id: StringName, p_max: float, p_per_hour: float) -> void:
	id = p_id
	max_value = p_max
	per_hour = p_per_hour
	value = p_max

func fraction() -> float:
	return value / max_value if max_value > 0.0 else 0.0

func is_empty() -> bool:
	return value <= 0.0

func drain(hours: float) -> void:
	if per_hour > 0.0 and value > 0.0:
		set_value(value - per_hour * hours)

# Returns how much was actually applied; the rest is wasted.
func add(amount: float) -> float:
	var before := value
	set_value(value + amount)
	return value - before

func fill() -> void:
	set_value(max_value)

func set_value(v: float) -> void:
	var before := value
	value = clampf(v, 0.0, max_value)
	if is_equal_approx(before, value):
		return
	changed.emit(value, max_value)
	if before > 0.0 and value <= 0.0:
		depleted.emit()
	elif before <= 0.0 and value > 0.0:
		restored.emit()
