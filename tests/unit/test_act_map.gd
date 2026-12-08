extends GutTest
## Act map generator (P2.4, PROJECT_CONTEXT "Run structure"): 6 columns of 2-3 lanes, then the
## boss; at least 1 elite, shrine, merchant and rest per map; seeded.

const SEEDS: int = 300

var _duel_foes: Array[FoeData] = []
var _elite_foes: Array[FoeData] = []
var _boss: FoeData


func _named(name: String) -> FoeData:
	var foe: FoeData = FoeData.new()
	foe.display_name = name
	return foe


func before_each() -> void:
	_duel_foes = [_named("Duelist A"), _named("Duelist B")] as Array[FoeData]
	_elite_foes = [_named("Elite A"), _named("Elite B")] as Array[FoeData]
	_boss = _named("Boss")


func _act(with_elites: bool = true) -> ActMapData:
	var act: ActMapData = ActMapData.new()
	act.duel_foes.append_array(_duel_foes)
	if with_elites:
		act.elite_foes.append_array(_elite_foes)
	act.boss = _boss
	return act


func _map(seed_value: int, act: ActMapData = null) -> ActMap:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return ActMapGenerator.generate(act if act != null else _act(), rng)


func _count(map: ActMap, type: MapStop.Type) -> int:
	var n: int = 0
	for column: Array[MapStop] in map.columns:
		for stop: MapStop in column:
			if stop.type == type:
				n += 1
	return n


func test_shape_is_six_columns_of_two_or_three_lanes() -> void:
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		assert_eq(map.columns.size(), 6)
		for c: int in map.columns.size():
			var column: Array[MapStop] = map.columns[c]
			assert_between(column.size(), 2, 3)
			for lane: int in column.size():
				assert_eq(column[lane].column, c)
				assert_eq(column[lane].lane, lane)


func test_first_column_is_all_duels() -> void:
	for s: int in SEEDS:
		for stop: MapStop in _map(s).columns[0]:
			assert_eq(stop.type, MapStop.Type.DUEL)


func test_every_map_has_each_required_stop() -> void:
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		for type: MapStop.Type in [
			MapStop.Type.ELITE, MapStop.Type.SHRINE, MapStop.Type.MERCHANT, MapStop.Type.REST
		]:
			assert_gt(_count(map, type), 0, "seed %d type %d" % [s, type])


func test_elites_avoid_column_one_and_the_last_column() -> void:
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		var last: int = map.columns.size() - 1
		for c: int in [0, 1, last]:
			for stop: MapStop in map.columns[c]:
				assert_ne(stop.type, MapStop.Type.ELITE, "seed %d column %d" % [s, c])


func test_every_stop_is_reachable_and_leads_on() -> void:
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		var last: int = map.columns.size() - 1
		for c: int in map.columns.size():
			var column: Array[MapStop] = map.columns[c]
			var reached: Dictionary = {}
			for stop: MapStop in column:
				assert_false(stop.next.is_empty(), "seed %d: dead end" % s)
				if c == last:
					assert_eq(stop.next, [0] as Array[int], "last column leads to the boss")
				else:
					for lane: int in stop.next:
						assert_between(lane, 0, map.columns[c + 1].size() - 1)
						reached[lane] = true
			if c < last:
				assert_eq(reached.size(), map.columns[c + 1].size(), "seed %d: orphan stop" % s)


func test_links_never_cross() -> void:
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		for c: int in map.columns.size() - 1:
			var column: Array[MapStop] = map.columns[c]
			for i: int in column.size() - 1:
				var upper: int = column[i].next.max()
				var lower: int = column[i + 1].next.min()
				assert_true(upper <= lower, "seed %d column %d stop %d crosses" % [s, c, i])


func test_fight_stops_get_foes_from_the_pools() -> void:
	var seen: Dictionary = {}
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		for column: Array[MapStop] in map.columns:
			for stop: MapStop in column:
				match stop.type:
					MapStop.Type.DUEL:
						assert_has(_duel_foes, stop.foe)
						seen[stop.foe] = true
					MapStop.Type.ELITE:
						assert_has(_elite_foes, stop.foe)
						seen[stop.foe] = true
					_:
						assert_null(stop.foe)
		assert_eq(map.boss, _boss)
	assert_eq(seen.size(), 4, "every foe in both pools gets picked")


func test_elite_falls_back_to_a_duel_foe_when_the_pool_is_empty() -> void:
	for s: int in SEEDS:
		var map: ActMap = _map(s, _act(false))
		for column: Array[MapStop] in map.columns:
			for stop: MapStop in column:
				if stop.type == MapStop.Type.ELITE:
					assert_has(_duel_foes, stop.foe)


func test_empty_duel_pool_leaves_foes_null() -> void:
	var act: ActMapData = ActMapData.new()
	var map: ActMap = _map(3, act)
	for column: Array[MapStop] in map.columns:
		for stop: MapStop in column:
			assert_null(stop.foe)
	assert_null(map.boss)


func _signature(map: ActMap) -> Array:
	var out: Array = []
	for column: Array[MapStop] in map.columns:
		for stop: MapStop in column:
			out.append([stop.column, stop.lane, stop.type, stop.next, stop.foe])
	return out


func test_same_seed_gives_the_same_map() -> void:
	assert_eq(_signature(_map(77)), _signature(_map(77)))


func test_different_seeds_give_different_maps() -> void:
	var distinct: Dictionary = {}
	for s: int in 20:
		distinct[str(_signature(_map(s)))] = true
	assert_gt(distinct.size(), 15, "seeds rarely repeat a map")


func test_stops_after_returns_the_linked_stops() -> void:
	for s: int in 50:
		var map: ActMap = _map(s)
		var last: int = map.columns.size() - 1
		for c: int in map.columns.size():
			for stop: MapStop in map.columns[c]:
				var after: Array[MapStop] = map.stops_after(c, stop.lane)
				if c == last:
					assert_eq(after.size(), 0, "the boss is next")
					continue
				assert_eq(after.size(), stop.next.size())
				for i: int in after.size():
					assert_eq(after[i], map.columns[c + 1][stop.next[i]])


func test_extra_links_happen_without_duplicates() -> void:
	var extra: int = 0
	for s: int in SEEDS:
		var map: ActMap = _map(s)
		for c: int in map.columns.size() - 1:
			var n: int = map.columns[c].size()
			var m: int = map.columns[c + 1].size()
			for i: int in n:
				var stop: MapStop = map.columns[c][i]
				for k: int in stop.next.size() - 1:
					assert_lt(stop.next[k], stop.next[k + 1], "unique and ascending")
				var span: int = ((i + 1) * m - 1) / n - (i * m) / n + 1
				if stop.next.size() > span:
					extra += 1
	assert_gt(extra, 0, "the extra-link branch runs")


func test_type_roll_follows_the_weights() -> void:
	# The raw draw, before forced conversions (which turn some duels into required stops).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var counts: Dictionary = {}
	var rolls: int = 20000
	for i: int in rolls:
		var type: MapStop.Type = ActMapGenerator._roll_type(rng)
		counts[type] = counts.get(type, 0) + 1
	var weights: Dictionary = {
		MapStop.Type.DUEL: Tuning.MAP_WEIGHT_DUEL,
		MapStop.Type.ELITE: Tuning.MAP_WEIGHT_ELITE,
		MapStop.Type.SHRINE: Tuning.MAP_WEIGHT_SHRINE,
		MapStop.Type.MERCHANT: Tuning.MAP_WEIGHT_MERCHANT,
		MapStop.Type.REST: Tuning.MAP_WEIGHT_REST,
	}
	for type: MapStop.Type in weights:
		assert_almost_eq(float(counts.get(type, 0)) / rolls, weights[type], 0.01)


func test_fights_per_path_is_about_four() -> void:
	# PROJECT_CONTEXT pacing: about 4 fights plus the boss per act. Average over random paths.
	var fights: int = 0
	var paths: int = 0
	for s: int in 500:
		var map: ActMap = _map(s)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = s
		var lane: int = rng.randi_range(0, map.columns[0].size() - 1)
		for c: int in map.columns.size():
			var stop: MapStop = map.columns[c][lane]
			if stop.is_fight():
				fights += 1
			lane = stop.next[rng.randi_range(0, stop.next.size() - 1)]
		paths += 1
	var mean: float = float(fights) / paths
	gut.p("fights per path: %.2f" % mean)
	assert_between(mean, 3.5, 4.5)


## A hand-built map with no duels left, so a missing type must come from a spare stop.
func _no_duel_map(types: Array) -> ActMap:
	var map: ActMap = ActMap.new()
	var first: Array[MapStop] = [MapStop.new(0, 0), MapStop.new(0, 1)] as Array[MapStop]
	map.columns.append(first)
	for c: int in types.size():
		var column: Array[MapStop] = []
		for lane: int in types[c].size():
			var stop: MapStop = MapStop.new(c + 1, lane)
			stop.type = types[c][lane]
			column.append(stop)
		map.columns.append(column)
	return map


func test_forcing_a_type_takes_only_a_spare_stop() -> void:
	var sh: MapStop.Type = MapStop.Type.SHRINE
	var me: MapStop.Type = MapStop.Type.MERCHANT
	var re: MapStop.Type = MapStop.Type.REST
	for s: int in 50:
		var map: ActMap = _no_duel_map([[sh, me], [re, re], [re, sh], [me, re], [sh, sh]])
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = s
		ActMapGenerator._force_required(map, rng)
		var counts: Dictionary = ActMapGenerator._counts(map)
		for type: MapStop.Type in ActMapGenerator.REQUIRED:
			assert_gt(counts.get(type, 0), 0, "seed %d type %d" % [s, type])
		for stop: MapStop in map.columns[1] + map.columns[5]:
			assert_ne(stop.type, MapStop.Type.ELITE, "elite lands in an allowed column")


func test_next_lanes_from_the_start_are_every_first_column_lane() -> void:
	var map: ActMap = _map(9)
	var all: Array[int] = []
	for lane: int in map.columns[0].size():
		all.append(lane)
	assert_eq(map.next_lanes(0, -1), all)


func test_next_lanes_follow_the_last_stop_links() -> void:
	var map: ActMap = _map(9)
	for lane: int in map.columns[2].size():
		assert_eq(map.next_lanes(3, lane), map.columns[2][lane].next)
