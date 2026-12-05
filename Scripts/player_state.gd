extends Node
# Runtime state owned by the player: health, the OmniTool, and the survival stats.
# Survival runs on a 1-second tick instead of every frame.

# Damage while a condition is active: [HP per hit, seconds between hits].
const DAMAGE := {
	&"suffocation": [10.0, 1.0],   # 100 HP in 10 s
	&"no_power": [5.0, 1.0],
	&"starvation": [25.0, 15.0],
	&"dehydration": [25.0, 15.0],
}
const SURVIVAL_TICK := 1.0 # seconds between survival updates
const MAX_CATCHUP := 5.0   # longest stall that is made up (for example after the app was in the background)

var health := Health.new(100.0)
var omnitool: OmniTool

var oxygen := SurvivalStat.new(&"oxygen", 1500.0, 100.0)
var suit_energy := SurvivalStat.new(&"suit_energy", 500.0, 15.0)
var food := SurvivalStat.new(&"food", 100.0, 2.5)
var water := SurvivalStat.new(&"water", 100.0, 5.0)

var drain_multiplier := 1.0 # debug only
var suit_equipped := false

var _acc := 0.0
var _timers := {} # damage source -> seconds accumulated

func _ready() -> void:
	omnitool = OmniTool.new()
	omnitool.name = "OmniTool"
	add_child(omnitool)
	PlayerInventory.equipment.slot_changed.connect(func(_i: int) -> void: _refresh_suit())
	_refresh_suit()

func _refresh_suit() -> void:
	suit_equipped = false
	for item in PlayerInventory.equipment.slots:
		if item != null and item.id == GameConst.ITEM_SPACE_SUIT:
			suit_equipped = true
			return

func refill_all() -> void:
	for s in [oxygen, suit_energy, food, water]:
		s.fill()

func _process(delta: float) -> void:
	if health.dead:
		return
	_acc = minf(_acc + delta, MAX_CATCHUP)
	while _acc >= SURVIVAL_TICK and not health.dead:
		_acc -= SURVIVAL_TICK
		_survival_tick()

func _survival_tick() -> void:
	var hours := SURVIVAL_TICK / GameConst.SURVIVAL_HOUR_SECONDS * drain_multiplier
	food.drain(hours)
	water.drain(hours)
	if suit_equipped:
		oxygen.drain(hours)
		suit_energy.drain(hours)
	_apply_damage()

func _apply_damage() -> void:
	var active := _damage_sources()
	for s in _timers.keys():
		if not active.has(s):
			_timers.erase(s)
	for s in active:
		_timers[s] = _timers.get(s, 0.0) + SURVIVAL_TICK
		var rule: Array = DAMAGE[s]
		if _timers[s] >= rule[1]:
			_timers[s] -= rule[1]
			health.damage(rule[0], s)

func _damage_sources() -> Array[StringName]:
	var out: Array[StringName] = []
	if not suit_equipped or oxygen.is_empty():
		out.append(&"suffocation")
	if suit_equipped and suit_energy.is_empty():
		out.append(&"no_power")
	if food.is_empty():
		out.append(&"starvation")
	if water.is_empty():
		out.append(&"dehydration")
	return out
