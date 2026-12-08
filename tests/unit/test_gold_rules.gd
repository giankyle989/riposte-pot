extends GutTest
## Gold rules (P2.22, PROJECT_CONTEXT "Gold"): starts at 0 each run, carries between acts, and
## is lost when the run ends (never saved to Meta).

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const KATANA: BladeData = preload("res://data/blades/katana.tres")


func after_each() -> void:
	RunState.reset()


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_run_starts_with_no_gold() -> void:
	RunState.gold = 120
	RunState.start_run(3, KATANA)
	assert_eq(RunState.gold, 0)


func test_gold_carries_into_the_next_act() -> void:
	RunState.start_run(3, KATANA)
	RunState.act_map = ActMap.new()
	RunState.gold = 75
	RunState.hp = 3
	RunState.charms.add(CharmData.new())
	RunState.stop_index = 7
	RunState.map_column = 6
	RunState.map_lane = 1
	RunState.map_path.assign([0, 1, 1, 0, 1, 1])
	RunState.begin_act(2)
	assert_eq(RunState.act, 2)
	assert_eq(RunState.gold, 75, "gold carries")
	assert_eq(RunState.hp, 3, "the run carries: HP")
	assert_eq(RunState.charms.items.size(), 1, "the run carries: charms")
	assert_eq(RunState.stop_index, 7, "stops keep counting for the duel seeds")
	assert_eq(RunState.map_column, 0, "a fresh map")
	assert_eq(RunState.map_lane, -1)
	assert_eq(RunState.map_path.size(), 0)
	assert_null(RunState.act_map)


func test_gold_is_lost_when_the_run_ends() -> void:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(1)
	main.on_stop_chosen(0)
	await _settle()
	main.on_duel_finished(false, 0, 30, 10.0)
	await _settle()
	assert_true(main.current_screen is RunEndScreen)
	main.on_restart()
	await _settle()
	assert_eq(RunState.gold, 0, "the next run starts with none")


func test_gold_is_never_saved() -> void:
	assert_false("gold" in Meta, "Meta holds unlocks only; gold dies with the run")
