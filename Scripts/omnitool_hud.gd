extends PanelContainer

@onready var power_button: Button = %PowerButton
@onready var status_label: Label = %StatusLabel
@onready var energy_bar: ProgressBar = %EnergyBar
@onready var marker: ColorRect = %Marker

func _ready() -> void:
	add_to_group(GameConst.GROUP_TOUCH_BLOCKER)
	power_button.touch_down.connect(_on_power_down)

func _on_power_down() -> void:
	PlayerState.omnitool.toggle_power()

func _process(_delta: float) -> void:
	var item := PlayerInventory.get_active_item()
	visible = item != null and item.id == GameConst.ITEM_OMNITOOL and not UIState.any_open()
	if not visible:
		return
	var omni := PlayerState.omnitool
	energy_bar.value = omni.energy / omni.max_energy * 100.0
	energy_bar.modulate = Color(1.0, 0.4, 0.3) if omni.is_low() else Color.WHITE
	marker.position.x = energy_bar.size.x * omni.low_energy_fraction - 1.0
	marker.size.y = energy_bar.size.y
	status_label.text = omni.status_text
	match omni.power:
		OmniTool.Power.OFF:
			power_button.text = "POWER ON"
		OmniTool.Power.ON:
			power_button.text = "POWER OFF"
		_:
			power_button.text = "..."
