class_name LootTable
extends Resource

@export var items: Array[ItemData] = []
@export var weights: Array[float] = []
@export_range(0.0, 1.0, 0.01) var double_chance := 0.35 # chance a rock holds 2 materials

func roll(rng: RandomNumberGenerator) -> Array[ItemData]:
	var result: Array[ItemData] = []
	if items.is_empty():
		return result
	var pool: Array = items.duplicate()
	var pool_w: Array = []
	for i in items.size():
		pool_w.append(weights[i] if i < weights.size() else 1.0)
	var count := 2 if rng.randf() < double_chance else 1
	count = mini(count, pool.size())
	for _n in count:
		var total := 0.0
		for w in pool_w:
			total += w
		var pick := rng.randf() * total
		var idx := pool.size() - 1
		for i in pool.size():
			pick -= pool_w[i]
			if pick <= 0.0:
				idx = i
				break
		result.append(pool[idx])
		pool.remove_at(idx)
		pool_w.remove_at(idx)
	return result
