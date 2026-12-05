class_name GameConst

# Groups
const GROUP_MINABLE := &"minable"
const GROUP_MINER := &"miner"
const GROUP_TOUCH_CONTROLS := &"touch_controls"
const GROUP_TOUCH_BLOCKER := &"touch_blocker" # visible controls in this group stop the joystick and look from starting under them
const GROUP_SPAWN_POINT := &"spawn_point"
const GROUP_PLAYER := &"player"

# Survival time: 1 survival hour is always 60 real seconds, on every planet
const SURVIVAL_HOUR_SECONDS := 60.0

# Item ids (the .tres file name must match)
const ITEM_OMNITOOL := &"omnitool"
const ITEM_SPACE_SUIT := &"space_suit"

# Physics layers (1-based, as used by set_collision_layer_value)
const LAYER_WORLD := 1
const LAYER_MINABLE := 2
const MASK_MINABLE := 1 << (LAYER_MINABLE - 1) # bitmask for ray queries
