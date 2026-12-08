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


func test_main_starts_a_run_on_the_map() -> void:
	assert_true(RunState.run_active)
	assert_eq(RunState.stop_index, 0)
	assert_true(_main.current_screen is MapScreen)
	assert_eq(_main.get_child_count(), 1, "one screen at a time")


func test_choosing_a_stop_opens_a_duel_with_run_hp() -> void:
	RunState.hp = 3
	_main.on_stop_chosen()
	await _settle()
	assert_true(_main.current_screen is DuelView)
	assert_eq((_main.current_screen as DuelView).start_hp, 3)
	assert_eq(_main.get_child_count(), 1)


func test_won_duel_updates_the_run_and_returns_to_the_map() -> void:
	_main.on_stop_chosen()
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
	_main.on_duel_finished(true, 5, 16, 30.0)
	await _settle()
	_main.on_duel_finished(true, 5, 10, 12.0)
	await _settle()
	assert_eq(RunState.gold, 26)
	assert_eq(RunState.biggest_draw, 30.0)
	assert_eq(RunState.stop_index, 2)


func test_lost_duel_ends_the_run() -> void:
	_main.on_duel_finished(false, 0, 0, 0.0)
	await _settle()
	assert_true(_main.current_screen is RunEndScreen)
	assert_false((_main.current_screen as RunEndScreen).won)
	assert_eq(RunState.hp, 0)
	assert_eq(RunState.foes_defeated, 0)
	assert_eq(RunState.duels_fought, 1)


func test_clearing_every_column_wins_the_run() -> void:
	var columns: int = _main.act.columns
	for i: int in columns:
		_main.on_duel_finished(true, 5, 10, 10.0)
		await _settle()
	assert_true(_main.current_screen is RunEndScreen)
	assert_true((_main.current_screen as RunEndScreen).won)
	assert_eq(RunState.foes_defeated, columns)


func test_restart_starts_a_new_run_on_the_map() -> void:
	_main.on_duel_finished(false, 0, 0, 0.0)
	await _settle()
	_main.on_restart()
	await _settle()
	assert_true(_main.current_screen is MapScreen)
	assert_true(RunState.run_active)
	assert_eq(RunState.hp, Tuning.HERO_START_HP)
	assert_eq(RunState.stop_index, 0)
	assert_eq(RunState.duels_fought, 0)
