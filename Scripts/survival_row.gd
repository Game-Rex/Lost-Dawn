class_name SurvivalRow
extends Control
# One HUD stat row. Put this on the container that holds your icon, label and bar.
# Works for health and the survival stats. Style everything in the editor; this script
# only feeds the bar, updates the number label, and swaps the fill color when low.

signal low_changed(is_low: bool) # connect an AnimationPlayer here for a warning pulse

@export_enum("health", "oxygen", "suit_energy", "food", "water") var stat_id := "health"
@export var bar: Range                        # ProgressBar or TextureProgressBar inside this row
@export var value_label: Label                # optional: shows the percentage
@export var percent_sign := false             # "93%" instead of "93"
@export_range(0.0, 1.0) var low_fraction := 0.2
@export var low_color := Color(0.88, 0.27, 0.26) # fill color while the stat is low

var _source: Object # the Health object or a SurvivalStat
var _low := false
var _normal_fill: StyleBox
var _low_fill: StyleBox
var _normal_tint := Color.WHITE

func _ready() -> void:
	_source = _find_source()
	if _source == null or bar == null:
		push_warning("SurvivalRow '%s': stat_id='%s' gave source=%s, bar=%s" % [name, stat_id, _source, bar])
		return
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.step = 0.0 # continuous, so small changes show on any bar type
	_prepare_low_look()
	_source.changed.connect(func(_v: float, _m: float) -> void: _refresh())
	_refresh()

func _find_source() -> Object:
	if stat_id == "health":
		return PlayerState.health
	return PlayerState.get(stat_id) as SurvivalStat

func _refresh() -> void:
	var f: float = _source.fraction()
	bar.value = f * 100.0
	if value_label:
		value_label.text = ("%d%%" if percent_sign else "%d") % ceili(f * 100.0)
	var low := f <= low_fraction
	if low != _low:
		_low = low
		_apply_low_look(low)
		low_changed.emit(low)

# Plain ProgressBar with a flat fill: swap in a copy of the fill in the low color.
# TextureProgressBar: tint the fill. Anything else: tint the whole bar.
func _prepare_low_look() -> void:
	if bar is TextureProgressBar:
		_normal_tint = (bar as TextureProgressBar).tint_progress
		return
	var fill := bar.get_theme_stylebox("fill")
	if fill is StyleBoxFlat:
		_normal_fill = fill
		_low_fill = fill.duplicate()
		(_low_fill as StyleBoxFlat).bg_color = low_color
	else:
		_normal_tint = bar.self_modulate

func _apply_low_look(low: bool) -> void:
	if bar is TextureProgressBar:
		(bar as TextureProgressBar).tint_progress = low_color if low else _normal_tint
	elif _low_fill != null:
		bar.add_theme_stylebox_override("fill", _low_fill if low else _normal_fill)
	else:
		bar.self_modulate = low_color if low else _normal_tint
