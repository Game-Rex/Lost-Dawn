extends Node
# Developer tools: a stats overlay and a registry of debug actions and readouts.
# Hidden automatically in release builds. Set FORCE_DISABLED to hide it in any build.
# All debug actions live in debug_actions.gd.

const FORCE_DISABLED := false

var enabled := false

var _actions := {} # category -> Array of {label, call}
var _readouts := {} # category -> Array of {label, call}
var _readout_nodes: Array[Dictionary] = [] # {node, label, call}
var _panel: PanelContainer
var _stats: Label
var _timer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = OS.is_debug_build() and not FORCE_DISABLED
	if not enabled:
		set_process(false)
		return
	DebugActions.register()
	_build_ui()

func add_action(category: String, label: String, callback: Callable) -> void:
	if not enabled:
		return
	if not _actions.has(category):
		_actions[category] = []
	_actions[category].append({"label": label, "call": callback})

func add_readout(category: String, label: String, getter: Callable) -> void:
	if not enabled:
		return
	if not _readouts.has(category):
		_readouts[category] = []
	_readouts[category].append({"label": label, "call": getter})

func toggle_stats() -> void:
	_stats.visible = not _stats.visible

func _categories() -> Array:
	var cats: Array = _actions.keys()
	for c in _readouts.keys():
		if not cats.has(c):
			cats.append(c)
	return cats

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	_stats = Label.new()
	_stats.position = Vector2(10, 6)
	_stats.visible = false
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.add_theme_font_size_override("font_size", 12)
	_stats.add_theme_color_override("font_outline_color", Color.BLACK)
	_stats.add_theme_constant_override("outline_size", 4)
	layer.add_child(_stats)

	var toggle := Button.new()
	toggle.text = "DBG"
	toggle.custom_minimum_size = Vector2(64, 36)
	toggle.add_to_group(GameConst.GROUP_TOUCH_BLOCKER)
	toggle.pressed.connect(_toggle_panel)
	layer.add_child(toggle)
	toggle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 6)

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.custom_minimum_size = Vector2(560, 320)
	_panel.add_to_group(GameConst.GROUP_TOUCH_BLOCKER)
	layer.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	_panel.add_child(margin)

	var tabs := TabContainer.new()
	margin.add_child(tabs)
	for cat in _categories():
		tabs.add_child(_build_page(cat))

func _build_page(category: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = category
	scroll.custom_minimum_size = Vector2(540, 250)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	for r in _readouts.get(category, []):
		var label := Label.new()
		box.add_child(label)
		_readout_nodes.append({"node": label, "label": r["label"], "call": r["call"]})
	for a in _actions.get(category, []):
		var button := Button.new()
		button.text = a["label"]
		button.custom_minimum_size = Vector2(0, 40)
		button.pressed.connect(a["call"])
		box.add_child(button)
	return scroll

func _toggle_panel() -> void:
	_panel.visible = not _panel.visible
	_refresh_readouts()

func _refresh_readouts() -> void:
	for n in _readout_nodes:
		n["node"].text = "%s: %s" % [n["label"], str(n["call"].call())]

func _process(delta: float) -> void:
	_timer += delta
	if _timer < 0.25:
		return
	_timer = 0.0
	if _stats.visible:
		_stats.text = "FPS %d  draws %d  tris %d  nodes %d  mem %.0f MB" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]
	if _panel.visible:
		_refresh_readouts()
