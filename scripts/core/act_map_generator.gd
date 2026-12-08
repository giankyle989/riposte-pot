class_name ActMapGenerator
extends RefCounted
## Builds a seeded act map (PROJECT_CONTEXT "Run structure"): act.columns columns of
## lanes_min-lanes_max stops, then the boss. Links never cross and every stop is reachable.
## The first column is all duels; the rest draw types by weight from Tuning, then any missing
## required type (elite, shrine, merchant, rest) is forced onto a stop that can spare its type.

const REQUIRED: Array[MapStop.Type] = [
	MapStop.Type.ELITE, MapStop.Type.SHRINE, MapStop.Type.MERCHANT, MapStop.Type.REST
]


static func generate(act: ActMapData, rng: RandomNumberGenerator) -> ActMap:
	var map: ActMap = ActMap.new()
	map.boss = act.boss
	for c: int in act.columns:
		var column: Array[MapStop] = []
		for lane: int in rng.randi_range(act.lanes_min, act.lanes_max):
			column.append(MapStop.new(c, lane))
		map.columns.append(column)
	_link(map, rng)
	_assign_types(map, rng)
	_force_required(map, rng)
	_assign_foes(map, act, rng)
	return map


## Stop i of n links to lanes floor(i*m/n)..floor(((i+1)*m - 1)/n) of the next m stops: every
## stop gets an in and an out link and none cross. Then a chance of one extra link one lane
## down, only where the next stop does not already start on that lane's neighbour.
static func _link(map: ActMap, rng: RandomNumberGenerator) -> void:
	var last: int = map.columns.size() - 1
	for c: int in map.columns.size():
		var column: Array[MapStop] = map.columns[c]
		if c == last:
			for stop: MapStop in column:
				stop.next = [0] as Array[int]
			continue
		var n: int = column.size()
		var m: int = map.columns[c + 1].size()
		for i: int in n:
			var low: int = (i * m) / n
			var high: int = ((i + 1) * m - 1) / n
			for j: int in range(low, high + 1):
				column[i].next.append(j)
		for i: int in n - 1:
			var high: int = column[i].next.back()
			var next_low: int = column[i + 1].next.front()
			var roll: float = rng.randf()
			if next_low > high and roll < Tuning.MAP_EXTRA_LINK_CHANCE:
				column[i].next.append(high + 1)


static func _assign_types(map: ActMap, rng: RandomNumberGenerator) -> void:
	var last: int = map.columns.size() - 1
	for c: int in range(1, map.columns.size()):
		for stop: MapStop in map.columns[c]:
			stop.type = _roll_type(rng)
			if stop.type == MapStop.Type.ELITE and not _elite_allowed(c, last):
				stop.type = MapStop.Type.DUEL


static func _roll_type(rng: RandomNumberGenerator) -> MapStop.Type:
	var roll: float = rng.randf()
	var weights: Array[float] = [
		Tuning.MAP_WEIGHT_DUEL,
		Tuning.MAP_WEIGHT_ELITE,
		Tuning.MAP_WEIGHT_SHRINE,
		Tuning.MAP_WEIGHT_MERCHANT,
		Tuning.MAP_WEIGHT_REST,
	]
	var types: Array[MapStop.Type] = [
		MapStop.Type.DUEL,
		MapStop.Type.ELITE,
		MapStop.Type.SHRINE,
		MapStop.Type.MERCHANT,
		MapStop.Type.REST,
	]
	for i: int in weights.size():
		if roll < weights[i]:
			return types[i]
		roll -= weights[i]
	return MapStop.Type.DUEL


static func _elite_allowed(column: int, last: int) -> bool:
	return column >= Tuning.MAP_ELITE_MIN_COLUMN and column < last


## For each required type the map lacks, convert a stop in an allowed column: a duel if there
## is one, else a stop whose type appears more than once (so no required type is lost).
static func _force_required(map: ActMap, rng: RandomNumberGenerator) -> void:
	var last: int = map.columns.size() - 1
	for type: MapStop.Type in REQUIRED:
		var counts: Dictionary = _counts(map)
		if counts.get(type, 0) > 0:
			continue
		var duels: Array[MapStop] = []
		var spare: Array[MapStop] = []
		for c: int in range(1, map.columns.size()):
			if type == MapStop.Type.ELITE and not _elite_allowed(c, last):
				continue
			for stop: MapStop in map.columns[c]:
				if stop.type == MapStop.Type.DUEL:
					duels.append(stop)
				elif counts[stop.type] > 1:
					spare.append(stop)
		var pool: Array[MapStop] = duels if not duels.is_empty() else spare
		pool[rng.randi_range(0, pool.size() - 1)].type = type


static func _counts(map: ActMap) -> Dictionary:
	var counts: Dictionary = {}
	for column: Array[MapStop] in map.columns:
		for stop: MapStop in column:
			counts[stop.type] = counts.get(stop.type, 0) + 1
	return counts


## Foe order (PROJECT_CONTEXT "Foe order"): duel_foes[0] opens the act and fights every column 0
## duel. A duel in column c draws uniformly from the other duel_foes whose slot (foe_index minus
## the opener's) is at most c, falling back to the opener when none qualifies. Elite stops draw
## from elite_foes, or by the duel rule while an act has no elites yet. Other stops have no foe.
static func _assign_foes(map: ActMap, act: ActMapData, rng: RandomNumberGenerator) -> void:
	for c: int in map.columns.size():
		for stop: MapStop in map.columns[c]:
			if not stop.is_fight():
				continue
			var pool: Array[FoeData] = _duel_pool(act.duel_foes, c)
			if stop.type == MapStop.Type.ELITE and not act.elite_foes.is_empty():
				pool = act.elite_foes
			if not pool.is_empty():
				stop.foe = pool[rng.randi_range(0, pool.size() - 1)]


static func _duel_pool(foes: Array[FoeData], column: int) -> Array[FoeData]:
	if foes.is_empty():
		return foes
	var opener: FoeData = foes[0]
	var pool: Array[FoeData] = []
	if column > 0:
		for foe: FoeData in foes.slice(1):
			if foe.foe_index - opener.foe_index <= column:
				pool.append(foe)
	if pool.is_empty():
		pool.append(opener)
	return pool
