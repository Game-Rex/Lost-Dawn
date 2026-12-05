class_name InventorySlot
extends Control

signal tapped(slot: InventorySlot)

const THEME_TYPE := &"InventorySlot"
const STYLE_KEYS := [&"normal", &"active", &"selected", &"invalid"]
const DEFAULT_ICON_PADDING := 10

static var _fallbacks := {} # built once, shared by every slot

var inventory: Inventory
var index := -1
var item: ItemData
var selected := false
var active := false
var use_mouse := true # hotbar slots turn this off and are tapped via raw touch

var _invalid := false
var _styles := {}
var _icon_padding := DEFAULT_ICON_PADDING

func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	for key in STYLE_KEYS:
		_styles[key] = _fallback(key)

func _ready() -> void:
	_apply_theme()

func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_apply_theme()

func _apply_theme() -> void:
	for key in STYLE_KEYS:
		if has_theme_stylebox(key, THEME_TYPE):
			_styles[key] = get_theme_stylebox(key, THEME_TYPE)
		else:
			_styles[key] = _fallback(key)
	if has_theme_constant(&"icon_padding", THEME_TYPE):
		_icon_padding = get_theme_constant(&"icon_padding", THEME_TYPE)
	else:
		_icon_padding = DEFAULT_ICON_PADDING
	queue_redraw()

static func _fallback(key: StringName) -> StyleBox:
	if _fallbacks.is_empty():
		_fallbacks[&"normal"] = _make_box(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.25), 2)
		_fallbacks[&"active"] = _make_box(Color(1.0, 0.75, 0.25, 0.5), Color(1, 1, 1, 0.25), 2)
		_fallbacks[&"selected"] = _make_box(Color(0.4, 0.9, 1.0, 0.12), Color(0.4, 0.9, 1.0, 1.0), 3)
		_fallbacks[&"invalid"] = _make_box(Color(1.0, 0.25, 0.25, 0.25), Color(1.0, 0.3, 0.3, 1.0), 3)
	return _fallbacks[key]

static func _make_box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(8)
	return box

func bind(p_inventory: Inventory, p_index: int) -> void:
	inventory = p_inventory
	index = p_index
	refresh()

func refresh() -> void:
	item = inventory.get_slot(index) if inventory else null
	queue_redraw()

func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()

func set_active(value: bool) -> void:
	active = value
	queue_redraw()

func flash_invalid() -> void:
	_invalid = true
	queue_redraw()
	await get_tree().create_timer(0.25).timeout
	_invalid = false
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not use_mouse:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit(self)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_styles[&"active"] if active else _styles[&"normal"], rect)
	if _invalid:
		draw_style_box(_styles[&"invalid"], rect)
	elif selected:
		draw_style_box(_styles[&"selected"], rect)
	if item == null:
		return
	var pad := Vector2(_icon_padding, _icon_padding)
	var tile := Rect2(pad, size - pad * 2.0)
	if item.icon:
		draw_texture_rect(item.icon, tile, false)
	else:
		draw_rect(tile, item.color)
