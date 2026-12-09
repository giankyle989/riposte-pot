extends GutTest
## Rest (P2.20): heal Tuning.REST_HEAL HP (capped at max) or remove one held charm, then back to
## the map. One choice per rest; Leave takes neither.

const REST_SCENE: PackedScene = preload("res://scenes/ui/rest.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func after_each() -> void:
	RunState.reset()


func _charm(id: StringName) -> CharmData:
	var charm: CharmData = CharmData.new()
	charm.id = id
	charm.display_name = String(id)
	return charm


func _hold(count: int) -> void:
	for i: int in count:
		RunState.charms.add(_charm(StringName("h%d" % i)))


func _screen() -> RestScreen:
	var screen: RestScreen = REST_SCENE.instantiate() as RestScreen
	add_child_autofree(screen)
	return screen


# --- Rules ---


func test_rest_heals_two() -> void:
	assert_eq(Tuning.REST_HEAL, 2)


func test_charm_remove_takes_one_slot_out() -> void:
	_hold(3)
	var removed: CharmData = RunState.charms.remove(1)
	assert_eq(removed.id, &"h1")
	assert_eq(RunState.charms.items.size(), 2)
	assert_false(RunState.charms.has(&"h1"))
	assert_null(RunState.charms.remove(5))
	assert_null(RunState.charms.remove(-1))


func test_rest_heal_caps_at_max_hp() -> void:
	RunState.hp = 2
	assert_true(RunState.rest_heal())
	assert_eq(RunState.hp, 4)
	assert_true(RunState.rest_heal())
	assert_eq(RunState.hp, RunState.max_hp)
	assert_false(RunState.rest_heal(), "HP is full")


# --- Screen ---


func test_rows_heal_remove_leave() -> void:
	_hold(1)
	assert_eq(_screen().rows(), PackedStringArray(["Heal 2 HP", "Remove a charm", "Leave"]))


func test_heal_asks_to_heal() -> void:
	RunState.hp = 3
	var screen: RestScreen = _screen()
	watch_signals(screen)
	screen.confirm()
	screen.confirm()
	assert_signal_emit_count(screen, "finished", 1)
	assert_signal_emitted_with_parameters(screen, "finished", [true, -1])


func test_heal_at_full_hp_says_so() -> void:
	var screen: RestScreen = _screen()
	watch_signals(screen)
	screen.confirm()
	assert_signal_not_emitted(screen, "finished")
	assert_eq(screen.message, RestScreen.FULL_HP)


func test_remove_with_no_charms_says_so() -> void:
	var screen: RestScreen = _screen()
	watch_signals(screen)
	screen.move_selection(1)
	screen.confirm()
	assert_false(screen.removing)
	assert_eq(screen.message, RestScreen.NO_CHARMS)
	assert_signal_not_emitted(screen, "finished")


func test_remove_lists_the_charms_then_asks() -> void:
	_hold(3)
	var screen: RestScreen = _screen()
	watch_signals(screen)
	screen.move_selection(1)
	screen.confirm()
	assert_true(screen.removing)
	assert_eq(screen.rows(), PackedStringArray(["Remove h0", "Remove h1", "Remove h2", "Back"]))
	screen.move_selection(2)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "finished", [false, 2])


func test_back_and_cancel_return_from_the_list() -> void:
	_hold(2)
	var screen: RestScreen = _screen()
	watch_signals(screen)
	screen.move_selection(1)
	screen.confirm()
	screen.back()
	assert_false(screen.removing)
	screen.confirm()
	screen.move_selection(9)
	screen.confirm()
	assert_false(screen.removing, "the Back row returns too")
	assert_signal_not_emitted(screen, "finished")


func test_leave_and_cancel_take_nothing() -> void:
	var screen: RestScreen = _screen()
	watch_signals(screen)
	screen.back()
	assert_signal_emitted_with_parameters(screen, "finished", [false, -1])


# --- Main flow ---


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _main_at_rest() -> MainFlow:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(1)
	RunState.act_map.columns[0][0].type = MapStop.Type.REST
	main.on_stop_chosen(0)
	await _settle()
	return main


func test_a_rest_stop_opens_the_rest() -> void:
	var main: MainFlow = await _main_at_rest()
	assert_true(main.current_screen is RestScreen)


func test_resting_heals_and_returns_to_the_map() -> void:
	var main: MainFlow = await _main_at_rest()
	RunState.hp = 1
	main.on_rest_finished(true, -1)
	await _settle()
	assert_eq(RunState.hp, 3)
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)


func test_removing_a_charm_frees_its_slot() -> void:
	var main: MainFlow = await _main_at_rest()
	_hold(2)
	main.on_rest_finished(false, 0)
	await _settle()
	assert_eq(RunState.charms.items.size(), 1)
	assert_eq(RunState.charms.items[0].id, &"h1")
	assert_eq(RunState.map_column, 1)


func test_leaving_changes_nothing() -> void:
	var main: MainFlow = await _main_at_rest()
	RunState.hp = 2
	_hold(1)
	main.on_rest_finished(false, -1)
	await _settle()
	assert_eq(RunState.hp, 2)
	assert_eq(RunState.charms.items.size(), 1)
	assert_true(main.current_screen is MapScreen)


func test_remove_rows_carry_the_charm_icon_id() -> void:
	_hold(2)
	var screen: RestScreen = _screen()
	assert_eq(screen.row_icon(0), &"", "the heal row has no icon")
	screen.removing = true
	assert_eq(screen.row_icon(0), &"h0")
	assert_eq(screen.row_icon(1), &"h1")
	assert_eq(screen.row_icon(2), &"", "Back")
