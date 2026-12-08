extends GutTest
## Arming an omen on the map (P2.17.1): left/right picks a held omen (or none) on the map; it is
## armed only when a fight stop is confirmed, and that duel starts with it.

const MAP_SCENE: PackedScene = preload("res://scenes/map.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const COIN: OmenData = preload("res://data/omens/coin.tres")
const STAKES: OmenData = preload("res://data/omens/double_stakes.tres")


func after_each() -> void:
	RunState.reset()


func _map() -> ActMap:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	return ActMapGenerator.generate(ActMapData.new(), rng)


func _screen(map: ActMap, column: int, lane: int, omens: Array[OmenData]) -> MapScreen:
	var screen: MapScreen = MAP_SCENE.instantiate() as MapScreen
	screen.setup(map, column, lane, [] as Array[int], "", omens)
	add_child_autofree(screen)
	return screen


## Moves the cursor onto the first reachable stop whose fight-ness is `fight`; false if none.
func _cursor_to(screen: MapScreen, map: ActMap, column: int, fight: bool) -> bool:
	screen.move_selection(-99)
	for i: int in screen.selectable.size():
		if map.columns[column][screen.cursor_lane()].is_fight() == fight:
			return true
		screen.move_selection(1)
	return false


func test_no_omen_is_chosen_when_the_map_opens() -> void:
	var screen: MapScreen = _screen(_map(), 0, -1, [COIN, STAKES] as Array[OmenData])
	assert_eq(screen.omen_choice, -1)


func test_cycling_goes_none_slot1_slot2_none_both_ways() -> void:
	var screen: MapScreen = _screen(_map(), 0, -1, [COIN, STAKES] as Array[OmenData])
	var seen: Array[int] = []
	for i: int in 3:
		screen.cycle_omen(1)
		seen.append(screen.omen_choice)
	assert_eq(seen, [0, 1, -1] as Array[int])
	screen.cycle_omen(-1)
	assert_eq(screen.omen_choice, 1, "left from none wraps to the last slot")


func test_the_label_names_the_slot_so_duplicates_differ() -> void:
	var screen: MapScreen = _screen(_map(), 0, -1, [COIN, COIN] as Array[OmenData])
	assert_eq(screen.omen_label(), "none")
	screen.cycle_omen(1)
	assert_eq(screen.omen_label(), "Coin Slip (slot 1)")
	screen.cycle_omen(1)
	assert_eq(screen.omen_label(), "Coin Slip (slot 2)")


func test_cycling_with_no_omens_stays_none() -> void:
	var screen: MapScreen = _screen(_map(), 0, -1, [] as Array[OmenData])
	screen.cycle_omen(1)
	screen.cycle_omen(-1)
	assert_eq(screen.omen_choice, -1)


func test_confirming_a_fight_stop_sends_the_chosen_omen() -> void:
	var map: ActMap = _map()
	var screen: MapScreen = _screen(map, 0, -1, [COIN, STAKES] as Array[OmenData])
	assert_true(_cursor_to(screen, map, 0, true), "seed 1 offers a fight in column 0")
	screen.cycle_omen(1)
	screen.cycle_omen(1)
	watch_signals(screen)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "stop_chosen", [screen.cursor_lane(), 1])


func test_confirming_a_non_fight_stop_sends_no_omen() -> void:
	var map: ActMap = _map()
	for column: int in map.columns.size():
		for lane: int in map.columns[column].size():
			var screen: MapScreen = _screen(map, column, lane, [COIN] as Array[OmenData])
			if _cursor_to(screen, map, column, false):
				screen.cycle_omen(1)
				assert_false(screen.omen_usable(), "omens only before a duel")
				watch_signals(screen)
				screen.confirm()
				assert_signal_emitted_with_parameters(
					screen, "stop_chosen", [screen.cursor_lane(), -1]
				)
				return
	fail_test("seed 1 has no non-fight stop; pick another seed")


func test_the_boss_stop_takes_an_omen() -> void:
	var map: ActMap = _map()
	var screen: MapScreen = _screen(map, map.columns.size(), 0, [COIN] as Array[OmenData])
	assert_true(screen.omen_usable())
	screen.cycle_omen(1)
	watch_signals(screen)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "stop_chosen", [0, 0])


# --- Main flow ---


func _main_on_seed(seed_value: int) -> MainFlow:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(seed_value)
	return main


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _first_lane(fight: bool) -> int:
	for lane: int in RunState.act_map.next_lanes(0, -1):
		if RunState.act_map.columns[0][lane].is_fight() == fight:
			return lane
	return -1


func test_an_armed_omen_reaches_the_duel_and_is_used_up() -> void:
	var main: MainFlow = _main_on_seed(1)
	RunState.omens.add(COIN)
	RunState.omens.add(STAKES)
	var lane: int = _first_lane(true)
	assert_ne(lane, -1, "seed 1 offers a fight in column 0")
	main.on_stop_chosen(lane, 1)
	await _settle()
	var duel: DuelView = main.current_screen as DuelView
	assert_eq(duel._model.modifiers().foe_hp_mult, 2.0, "Double Stakes is armed")
	assert_eq(RunState.omens.items, [COIN] as Array[OmenData], "the other omen stays held")
	assert_null(RunState.armed_omen, "used up when the duel starts")


func test_choosing_no_omen_arms_nothing() -> void:
	var main: MainFlow = _main_on_seed(1)
	RunState.omens.add(STAKES)
	main.on_stop_chosen(_first_lane(true))
	await _settle()
	var duel: DuelView = main.current_screen as DuelView
	assert_eq(duel._model.modifiers().foe_hp_mult, 1.0)
	assert_eq(RunState.omens.items.size(), 1)


func test_a_non_fight_stop_keeps_the_omen_held() -> void:
	var main: MainFlow = _main_on_seed(1)
	RunState.omens.add(STAKES)
	var lane: int = _first_lane(false)
	if lane == -1:
		pass_test("seed 1 has no non-fight stop in column 0")
		return
	main.on_stop_chosen(lane, 0)
	await _settle()
	assert_eq(RunState.omens.items.size(), 1)
	assert_null(RunState.armed_omen)
