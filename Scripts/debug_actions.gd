class_name DebugActions

static func register() -> void:
	var d = DebugTools

	# Tools
	d.add_action("Tools", "Toggle stats overlay", d.toggle_stats)
	for s in [0.5, 1.0, 2.0, 5.0]:
		d.add_action("Tools", "Time scale x%s" % s, func() -> void: Engine.time_scale = s)
	d.add_action("Tools", "Print scene tree", _print_tree)

	# World
	d.add_action("World", "Rock census (HP and loot)", _rock_census)

	# OmniTool
	d.add_readout("OmniTool", "Energy", func() -> String: return "%.1f" % PlayerState.omnitool.energy)
	d.add_readout("OmniTool", "Power", func() -> String: return OmniTool.Power.keys()[PlayerState.omnitool.power])
	d.add_readout("OmniTool", "Status", func() -> String: return PlayerState.omnitool.status_text)
	d.add_action("OmniTool", "Recharge", func() -> void: PlayerState.omnitool.recharge())
	d.add_action("OmniTool", "Set energy to 25%", func() -> void: PlayerState.omnitool.energy = 25.0)
	d.add_action("OmniTool", "Power ON instantly", func() -> void: PlayerState.omnitool.power = OmniTool.Power.ON)
	d.add_action("OmniTool", "Power OFF instantly", func() -> void: PlayerState.omnitool.power = OmniTool.Power.OFF)
	d.add_action("OmniTool", "Print balance table", _omnitool_balance)
	
	# Player
	d.add_readout("Player", "Health", func() -> String: return "%d / %d" % [PlayerState.health.current, PlayerState.health.max_health])
	d.add_readout("Player", "Position", _player_position)
	d.add_action("Player", "Damage 25", func() -> void: PlayerState.health.damage(25.0, &"debug"))
	d.add_action("Player", "Heal to full", func() -> void: PlayerState.health.heal(PlayerState.health.max_health))
	d.add_action("Player", "Kill (respawns)", func() -> void: PlayerState.health.kill(&"debug"))
	d.add_action("Player", "Teleport to spawn", _teleport_to_spawn)
	d.add_action("Player", "Test kill plane (drop below world)", _drop_below_world)

	# Time
	d.add_readout("Time", "Phase", _clock_phase)
	d.add_readout("Time", "Cycle time", func() -> String: return "%d / %d s" % [GameClock.planet_time, GameClock.planet.cycle_seconds()])
	d.add_readout("Time", "Total survival", func() -> String: return "%.1f min" % (GameClock.total_elapsed / 60.0))
	d.add_action("Time", "Set dawn", func() -> void: GameClock.set_planet_time(0.0))
	d.add_action("Time", "Set noon", func() -> void: GameClock.set_planet_time(GameClock.planet.day_seconds * 0.5))
	d.add_action("Time", "Set dusk", func() -> void: GameClock.set_planet_time(GameClock.planet.day_seconds * 0.95))
	d.add_action("Time", "Set midnight", func() -> void: GameClock.set_planet_time(GameClock.planet.day_seconds + GameClock.planet.night_seconds * 0.5))
	for s in [1.0, 10.0, 30.0, 60.0]:
		d.add_action("Time", "Clock speed x%s" % s, func() -> void: GameClock.time_scale = s)

	# Inventory
	for f in DirAccess.get_files_at("res://items"):
		var fname := f.trim_suffix(".remap")
		if fname.ends_with(".tres"):
			var item := load("res://items/" + fname) as ItemData
			if item:
				d.add_action("Inventory", "Give " + item.display_name, func() -> void: PlayerInventory.bag.add_item(item))
	d.add_action("Inventory", "Clear bag", _clear_bag)
	
	# Survival
	for pair in [["Oxygen", "oxygen"], ["Suit energy", "suit_energy"], ["Food", "food"], ["Water", "water"]]:
		var stat_name: String = pair[1]
		d.add_readout("Survival", pair[0], func() -> String:
			var s: SurvivalStat = PlayerState.get(stat_name)
			return "%d / %d" % [s.value, s.max_value])
		d.add_action("Survival", "Empty " + pair[0], func() -> void: (PlayerState.get(stat_name) as SurvivalStat).set_value(0.0))
	d.add_readout("Survival", "Suit equipped", func() -> String: return str(PlayerState.suit_equipped))
	d.add_action("Survival", "Refill all", PlayerState.refill_all)
	for m in [1.0, 10.0, 30.0]:
		d.add_action("Survival", "Drain speed x%s" % m, func() -> void: PlayerState.drain_multiplier = m)

static func _clear_bag() -> void:
	for i in PlayerInventory.bag.slot_size():
		PlayerInventory.bag.set_slot(i, null)

static func _print_tree() -> void:
	(Engine.get_main_loop() as SceneTree).root.print_tree_pretty()

static func _rock_census() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var hps: Array[float] = []
	var counts := {}
	for r in tree.get_nodes_in_group(GameConst.GROUP_MINABLE):
		hps.append(r.max_health)
		for item in r.contents:
			counts[item.display_name] = counts.get(item.display_name, 0) + 1
	if hps.is_empty():
		print("No minable rocks found")
		return
	hps.sort()
	print("Rocks: %d  HP min / median / max: %d / %d / %d" % [hps.size(), hps[0], hps[int(hps.size() * 0.5)], hps[-1]])
	print("Materials: ", counts)

static func _omnitool_balance() -> void:
	var t := OmniTool.new()
	for m in [7.0, 9.0, 10.0, 12.0, 16.0]:
		var hp: float = 30.0 * m
		var energy := t.max_energy
		var shots := 0
		var path := PackedStringArray(["%.2f" % energy])
		while t.block_reason_for(hp, energy) == "":
			energy -= t.shot_cost(hp)
			shots += 1
			path.append("%.2f" % energy)
		print("%.1f m (HP %d): charge %.2fs, cost %.2f, rocks: %d, energy: %s" % [m, int(hp), t.charge_time(hp), t.shot_cost(hp), shots, " > ".join(path)])
	t.free()

static func _player() -> Node3D:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group(GameConst.GROUP_PLAYER) as Node3D

static func _player_position() -> String:
	var p := _player()
	if p == null:
		return "n/a"
	return "%.1f, %.1f, %.1f" % [p.global_position.x, p.global_position.y, p.global_position.z]

static func _teleport_to_spawn() -> void:
	var p := _player()
	if p:
		p.teleport_to_spawn()

static func _drop_below_world() -> void:
	var p := _player()
	if p:
		p.global_position.y = -40.0

static func _clock_phase() -> String:
	return "Day %d, %s" % [GameClock.planet_day, "daytime" if GameClock.is_day() else "night"]
