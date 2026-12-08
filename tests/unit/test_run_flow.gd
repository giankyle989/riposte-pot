extends GutTest
## Scene flow (P2.3): main -> map -> stop (duel) -> map -> ... -> run end, with RunState
## carrying the run between screens. Placeholder map and run end until P2.4-P2.6.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

var _main: MainFlow


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(_main)
	await _settle()


func after_each() -> void:
	RunState.reset()


## Screen swaps are deferred, so give them two frames to land.
func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## Picks the first reachable stop and plays it out (winning any fight) back to the map.
func _advance_one() -> void:
	var lane: int = RunState.act_map.next_lanes(RunState.map_column, RunState.map_lane)[0]
	var stop: MapStop = RunState.act_map.columns[RunState.map_column][lane]
	_main.on_stop_chosen(lane)
	await _settle()
	if _main.current_screen is ShrineScreen:
		_main.on_shrine_finished(null, -1)
		await _settle()
	if _main.current_screen is MerchantScreen:
		_main.on_merchant_left()
		await _settle()
	if stop.is_fight():
		_main.on_duel_finished(true, 5, 10, 10.0)
		await _settle()


func test_main_starts_a_run_on_a_generated_map() -> void:
	assert_true(RunState.run_active)
	assert_eq(RunState.stop_index, 0)
	assert_not_null(RunState.act_map)
	assert_eq(RunState.act_map.columns.size(), _main.act.columns)
	assert_true(_main.current_screen is MapScreen)
	assert_eq(_main.get_child_count(), 1, "one screen at a time")


func test_the_map_is_the_same_for_the_same_seed() -> void:
	var first: ActMap = RunState.act_map
	var again: ActMap = ActMapGenerator.generate(_main.act, RunState.map_rng())
	for c: int in first.columns.size():
		assert_eq(first.columns[c].size(), again.columns[c].size())


func test_choosing_a_stop_opens_a_duel_with_run_hp_and_its_foe() -> void:
	RunState.hp = 3
	_main.on_stop_chosen(0)
	await _settle()
	assert_true(_main.current_screen is DuelView)
	var duel: DuelView = _main.current_screen as DuelView
	assert_eq(duel.start_hp, 3)
	assert_eq(duel.foe, RunState.act_map.columns[0][0].foe)
	assert_eq(RunState.map_lane, 0)
	assert_eq(_main.get_child_count(), 1)


func test_the_duel_gets_the_run_build() -> void:
	RunState.blade = RunState.blade.duplicate() as BladeData
	RunState.blade.window_mult = 0.8
	_main.on_stop_chosen(0)
	await _settle()
	var duel: DuelView = _main.current_screen as DuelView
	assert_eq(duel._model.modifiers().window_mult, 0.8)


func test_won_duel_updates_the_run_and_returns_to_the_map() -> void:
	_main.on_stop_chosen(0)
	await _settle()
	_main.on_duel_finished(true, 4, 16, 16.0)
	await _settle()
	assert_true(_main.current_screen is MapScreen)
	assert_eq(RunState.hp, 4, "the duel's HP already includes the win heal")
	assert_eq(RunState.gold, 16)
	assert_eq(RunState.foes_defeated, 1)
	assert_eq(RunState.duels_fought, 1)
	assert_eq(RunState.biggest_draw, 16.0)
	assert_eq(RunState.stop_index, 1)
	assert_eq(RunState.map_column, 1)


func test_gold_and_biggest_draw_accumulate() -> void:
	_main.on_stop_chosen(0)
	await _settle()
	_main.on_duel_finished(true, 5, 16, 30.0)
	await _settle()
	assert_eq(RunState.gold, 16)
	assert_eq(RunState.biggest_draw, 30.0)
	_main.on_duel_finished(true, 5, 10, 12.0)
	await _settle()
	assert_eq(RunState.gold, 26)
	assert_eq(RunState.biggest_draw, 30.0)


func test_a_stop_not_built_yet_completes_with_a_notice() -> void:
	_main.start_run(1)
	await _settle()
	var map: ActMap = RunState.act_map
	# Walk until a non-fight stop is reachable, then take it.
	for guard: int in map.columns.size():
		var lanes: Array[int] = map.next_lanes(RunState.map_column, RunState.map_lane)
		for lane: int in lanes:
			var stop: MapStop = map.columns[RunState.map_column][lane]
			if stop.type == MapStop.Type.REST:
				var column: int = RunState.map_column
				_main.on_stop_chosen(lane)
				await _settle()
				assert_true(_main.current_screen is MapScreen, "no screen for it yet")
				assert_ne((_main.current_screen as MapScreen).notice, "")
				assert_eq(RunState.map_column, column + 1)
				assert_eq(RunState.map_path.back(), lane, "marked visited")
				return
		await _advance_one()
	fail_test("seed 1's first-lane path offered no non-fight stop; pick another seed")


func test_lost_duel_ends_the_run() -> void:
	_main.on_stop_chosen(0)
	await _settle()
	_main.on_duel_finished(false, 0, 0, 0.0)
	await _settle()
	assert_true(_main.current_screen is RunEndScreen)
	assert_false((_main.current_screen as RunEndScreen).won)
	var foe: FoeData = RunState.act_map.columns[0][0].foe
	if foe == null:
		foe = _main.act.duel_foes[0]
	assert_eq((_main.current_screen as RunEndScreen).slain_by, foe.display_name)
	assert_eq(RunState.hp, 0)
	assert_eq(RunState.foes_defeated, 0)
	assert_eq(RunState.duels_fought, 1)


func _clear_columns() -> void:
	for i: int in _main.act.columns:
		await _advance_one()


func test_clearing_every_column_leads_to_the_boss() -> void:
	await _clear_columns()
	assert_true(_main.current_screen is MapScreen)
	var map: MapScreen = _main.current_screen as MapScreen
	assert_eq(map.selectable, [0] as Array[int], "the boss is the only stop")
	assert_true(map.at_boss())
	assert_eq(RunState.map_path.size(), _main.act.columns)


func test_the_boss_stop_opens_the_boss_duel() -> void:
	await _clear_columns()
	_main.on_stop_chosen(0)
	await _settle()
	assert_true(_main.current_screen is DuelView)
	assert_eq((_main.current_screen as DuelView).foe, _main.act.boss)


func test_beating_the_boss_wins_the_run() -> void:
	await _clear_columns()
	_main.on_stop_chosen(0)
	await _settle()
	var gold_before: int = RunState.gold
	_main.on_duel_finished(true, 5, 60, 10.0)
	await _settle()
	assert_eq(RunState.gold, gold_before + 60)
	assert_true(_main.current_screen is RunEndScreen)
	assert_true((_main.current_screen as RunEndScreen).won)
	assert_eq(RunState.foes_defeated, _fights_on_path() + 1)


func test_losing_to_the_boss_ends_the_run() -> void:
	await _clear_columns()
	_main.on_stop_chosen(0)
	await _settle()
	_main.on_duel_finished(false, 0, 0, 0.0)
	await _settle()
	var end: RunEndScreen = _main.current_screen as RunEndScreen
	assert_false(end.won)
	assert_eq(end.slain_by, _main.act.boss.display_name)


func test_an_act_without_a_boss_wins_after_the_last_column() -> void:
	var act: ActMapData = _main.act.duplicate() as ActMapData
	act.boss = null
	_main.act = act
	_main.start_run(1)
	await _settle()
	await _clear_columns()
	assert_true(_main.current_screen is RunEndScreen)
	assert_true((_main.current_screen as RunEndScreen).won)


func _fights_on_path() -> int:
	var n: int = 0
	for c: int in RunState.map_path.size():
		if RunState.act_map.columns[c][RunState.map_path[c]].is_fight():
			n += 1
	return n


func test_restart_starts_a_new_run_on_the_map() -> void:
	_main.on_stop_chosen(0)
	await _settle()
	_main.on_duel_finished(false, 0, 0, 0.0)
	await _settle()
	_main.on_restart()
	await _settle()
	assert_true(_main.current_screen is MapScreen)
	assert_true(RunState.run_active)
	assert_eq(RunState.hp, Tuning.HERO_START_HP)
	assert_eq(RunState.stop_index, 0)
	assert_eq(RunState.duels_fought, 0)
