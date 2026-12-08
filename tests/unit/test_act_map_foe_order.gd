extends GutTest
## Act map foe order (P2.7.1, PROJECT_CONTEXT "Foe order"): column 0 is the act's opening foe;
## a duel in column c draws from the other regular foes whose slot is at most c.

const SEEDS: int = 300
const ACT1: ActMapData = preload("res://data/acts/act1.tres")


func _named(name: String) -> FoeData:
	var foe: FoeData = FoeData.new()
	foe.display_name = name
	return foe


func _map(seed_value: int, act: ActMapData) -> ActMap:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return ActMapGenerator.generate(act, rng)


## A regular pool in slot order, starting at foe index first_index (act 2 starts at 6).
func _ordered_act(count: int, first_index: int = 0) -> ActMapData:
	var act: ActMapData = ActMapData.new()
	for slot: int in count:
		var foe: FoeData = _named("Slot %d" % slot)
		foe.foe_index = first_index + slot
		act.duel_foes.append(foe)
	act.elite_foes.append(_named("Elite"))
	return act


func _slot(act: ActMapData, foe: FoeData) -> int:
	return foe.foe_index - act.duel_foes[0].foe_index


func test_first_column_is_always_the_opening_foe() -> void:
	var act: ActMapData = _ordered_act(4)
	for s: int in SEEDS:
		for stop: MapStop in _map(s, act).columns[0]:
			assert_eq(stop.foe, act.duel_foes[0])


func test_later_duels_skip_the_opener_and_harder_foes() -> void:
	var act: ActMapData = _ordered_act(4)
	for s: int in SEEDS:
		var map: ActMap = _map(s, act)
		for c: int in range(1, map.columns.size()):
			for stop: MapStop in map.columns[c]:
				if stop.type != MapStop.Type.DUEL:
					continue
				var slot: int = _slot(act, stop.foe)
				assert_between(slot, 1, c, "column %d drew slot %d" % [c, slot])


func test_each_unlocked_foe_appears_by_its_column() -> void:
	var act: ActMapData = _ordered_act(4)
	var first_seen: Dictionary = {}
	for s: int in SEEDS:
		var map: ActMap = _map(s, act)
		for c: int in map.columns.size():
			for stop: MapStop in map.columns[c]:
				if stop.type == MapStop.Type.DUEL:
					var slot: int = _slot(act, stop.foe)
					first_seen[slot] = mini(first_seen.get(slot, c), c)
	assert_eq(first_seen, {0: 0, 1: 1, 2: 2, 3: 3})


func test_later_columns_draw_evenly() -> void:
	var act: ActMapData = _ordered_act(4)
	var counts: Array[int] = [0, 0, 0, 0]
	var total: int = 0
	for s: int in SEEDS * 4:
		var map: ActMap = _map(s, act)
		for c: int in range(3, map.columns.size()):
			for stop: MapStop in map.columns[c]:
				if stop.type == MapStop.Type.DUEL:
					counts[_slot(act, stop.foe)] += 1
					total += 1
	assert_eq(counts[0], 0)
	for slot: int in range(1, 4):
		assert_almost_eq(float(counts[slot]) / total, 1.0 / 3.0, 0.03, "slot %d" % slot)


func test_a_lone_opener_fights_every_duel() -> void:
	var act: ActMapData = _ordered_act(1)
	for s: int in 50:
		for column: Array[MapStop] in _map(s, act).columns:
			for stop: MapStop in column:
				if stop.type == MapStop.Type.DUEL:
					assert_eq(stop.foe, act.duel_foes[0])


func test_slots_count_from_the_act_opener() -> void:
	var act: ActMapData = _ordered_act(4, 6)
	for s: int in 50:
		var map: ActMap = _map(s, act)
		assert_eq(map.columns[0][0].foe, act.duel_foes[0])
		for stop: MapStop in map.columns[1]:
			if stop.type == MapStop.Type.DUEL:
				assert_eq(stop.foe, act.duel_foes[1])


func test_act1_opens_with_the_ronin() -> void:
	var act: ActMapData = ACT1
	for s: int in 50:
		for stop: MapStop in _map(s, act).columns[0]:
			assert_eq(stop.foe.display_name, "Ronin")


func test_elites_without_a_pool_follow_the_slot_rule() -> void:
	var act: ActMapData = _ordered_act(4)
	act.elite_foes.clear()
	for s: int in SEEDS:
		var map: ActMap = _map(s, act)
		for c: int in map.columns.size():
			for stop: MapStop in map.columns[c]:
				if stop.type == MapStop.Type.ELITE:
					assert_between(_slot(act, stop.foe), 1, c)


func test_opener_fills_columns_before_any_other_foe_unlocks() -> void:
	var act: ActMapData = _ordered_act(1)
	for index: int in [5, 6]:
		var foe: FoeData = _named("Index %d" % index)
		foe.foe_index = index
		act.duel_foes.append(foe)
	for s: int in 50:
		var map: ActMap = _map(s, act)
		for c: int in map.columns.size():
			for stop: MapStop in map.columns[c]:
				if stop.type != MapStop.Type.DUEL:
					continue
				var expected: FoeData = act.duel_foes[0] if c < 5 else act.duel_foes[1]
				assert_eq(stop.foe, expected, "column %d" % c)


func test_act1_later_fights_follow_the_slots() -> void:
	var act: ActMapData = ACT1
	for s: int in 50:
		var map: ActMap = _map(s, act)
		for c: int in range(1, map.columns.size()):
			for stop: MapStop in map.columns[c]:
				if stop.type == MapStop.Type.ELITE:
					assert_eq(stop.foe.display_name, "Twin Kunoichi")
				elif stop.type == MapStop.Type.DUEL:
					assert_ne(stop.foe.display_name, "Ronin")
					assert_between(_slot(act, stop.foe), 1, c)


func test_act1_pool_is_in_slot_order() -> void:
	var act: ActMapData = ACT1
	for i: int in range(1, act.duel_foes.size()):
		assert_gt(act.duel_foes[i].foe_index, act.duel_foes[i - 1].foe_index)
