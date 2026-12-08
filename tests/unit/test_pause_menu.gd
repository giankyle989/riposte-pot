extends GutTest
## Pause menu (P2.26): Resume, Settings, Quit run, in the duel and on the map. Cancel or pause
## resumes; Settings opens over the menu; Quit run asks first (No is the default) and ends the
## run as abandoned. Keyboard and gamepad reach every row through the ui_* actions.

const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/pause_menu.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DUEL_SCENE: PackedScene = preload("res://scenes/duel.tscn")
const RONIN: FoeData = preload("res://data/foes/ronin.tres")


func after_each() -> void:
	RunState.reset()


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _menu() -> PauseMenu:
	var menu: PauseMenu = PAUSE_SCENE.instantiate() as PauseMenu
	add_child_autofree(menu)
	return menu


func test_rows() -> void:
	assert_eq(_menu().rows(), PackedStringArray(["Resume", "Settings", "Quit run"]))


func test_resume_and_cancel_resume_once() -> void:
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	menu.confirm()
	menu.back()
	assert_signal_emit_count(menu, "resumed", 1)


func test_settings_open_over_the_menu_and_close_back_to_it() -> void:
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	menu.move_selection(1)
	menu.confirm()
	assert_true(menu.settings_open())
	menu.back()
	assert_signal_not_emitted(menu, "resumed", "the settings screen has the input")
	menu.close_settings()
	assert_false(menu.settings_open())
	assert_eq(menu.rows()[menu.cursor], "Settings")


func test_quit_asks_first_with_no_selected() -> void:
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	menu.move_selection(2)
	menu.confirm()
	assert_true(menu.confirming)
	assert_eq(menu.rows(), PackedStringArray(["No, keep playing", "Yes, quit the run"]))
	assert_eq(menu.cursor, 0)
	menu.confirm()
	assert_false(menu.confirming, "No returns to the menu")
	assert_signal_not_emitted(menu, "quit_confirmed")


func test_quit_yes_quits_once() -> void:
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	menu.move_selection(2)
	menu.confirm()
	menu.move_selection(1)
	menu.confirm()
	menu.back()
	assert_signal_emit_count(menu, "quit_confirmed", 1)
	assert_signal_not_emitted(menu, "resumed")


func test_cancel_in_the_question_returns_to_the_menu() -> void:
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	menu.move_selection(2)
	menu.confirm()
	menu.back()
	assert_false(menu.confirming)
	assert_signal_not_emitted(menu, "resumed")


func test_the_cursor_wraps() -> void:
	var menu: PauseMenu = _menu()
	menu.move_selection(-1)
	assert_eq(menu.rows()[menu.cursor], "Quit run")


# --- Duel ---


func _duel() -> DuelView:
	var duel: DuelView = DUEL_SCENE.instantiate() as DuelView
	duel.foe = RONIN
	add_child_autofree(duel)
	return duel


func test_pausing_a_duel_opens_the_menu_and_resume_closes_it() -> void:
	var duel: DuelView = _duel()
	duel.pause()
	await _settle()
	assert_true(duel.is_paused())
	assert_not_null(duel.pause_menu())
	var clock: float = duel._model.clock
	await _settle()
	assert_eq(duel._model.clock, clock, "the duel clock stands still")
	duel.pause_menu().resumed.emit()
	await _settle()
	assert_false(duel.is_paused())
	assert_null(duel.pause_menu())


func test_quitting_from_a_duel_reports_it() -> void:
	var duel: DuelView = _duel()
	watch_signals(duel)
	duel.pause()
	await _settle()
	duel.pause_menu().quit_confirmed.emit()
	assert_signal_emitted(duel, "quit_run")


# --- Main flow ---


func _main() -> MainFlow:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(1)
	await _settle()
	return main


func test_quitting_a_duel_ends_the_run_as_abandoned() -> void:
	var main: MainFlow = await _main()
	main.on_stop_chosen(0)
	await _settle()
	(main.current_screen as DuelView).quit_run.emit()
	await _settle()
	assert_true(main.current_screen is RunEndScreen)
	var end: RunEndScreen = main.current_screen as RunEndScreen
	assert_eq(end.title(), "Run abandoned")
	assert_eq(end.subtitle(), "")


func test_the_map_pause_opens_the_menu_and_resume_returns() -> void:
	var main: MainFlow = await _main()
	(main.current_screen as MapScreen).pause_requested.emit()
	await _settle()
	assert_true(main.current_screen is PauseMenu)
	(main.current_screen as PauseMenu).resumed.emit()
	await _settle()
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 0)


func test_quitting_from_the_map_ends_the_run() -> void:
	var main: MainFlow = await _main()
	(main.current_screen as MapScreen).pause_requested.emit()
	await _settle()
	(main.current_screen as PauseMenu).quit_confirmed.emit()
	await _settle()
	assert_true(main.current_screen is RunEndScreen)
	assert_eq((main.current_screen as RunEndScreen).title(), "Run abandoned")
