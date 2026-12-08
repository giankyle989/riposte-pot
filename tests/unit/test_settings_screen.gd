extends GutTest
## Settings screen (P2.25): Up/Down picks a row (wrapping), Left/Right changes it, Accept
## toggles or cycles, Back or Cancel closes. Each change applies and saves at once. Uses a
## scratch Meta, never the real save.

const SETTINGS_SCENE: PackedScene = preload("res://scenes/ui/settings.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const META_SCRIPT: GDScript = preload("res://scripts/meta.gd")
const DIR: String = "user://test_settings_screen"

var _meta: Node


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + name)
	_meta = META_SCRIPT.new()
	_meta.save_path = DIR + "/save.json"
	autofree(_meta)


func after_all() -> void:
	for name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + name)
	DirAccess.remove_absolute(DIR)
	Meta.apply_settings()


func _screen() -> SettingsScreen:
	var screen: SettingsScreen = SETTINGS_SCENE.instantiate() as SettingsScreen
	screen.setup(_meta)
	add_child_autofree(screen)
	return screen


func test_rows_show_every_setting_then_back() -> void:
	var expected: PackedStringArray = [
		"Master volume  100%",
		"Music volume  100%",
		"SFX volume  100%",
		"Window  Windowed",
		"Shake and flash  100%",
		"Reduce flashes  Off",
		"Slow motion  On",
		"Button prompts  Auto",
		"Back",
	]
	assert_eq(_screen().rows(), expected)


func test_left_right_step_a_percent_by_ten_and_clamp() -> void:
	var screen: SettingsScreen = _screen()
	screen.change(-1)
	assert_eq(_meta.master_volume, 90)
	for i: int in 12:
		screen.change(-1)
	assert_eq(_meta.master_volume, 0)
	screen.change(1)
	assert_eq(_meta.master_volume, 10)
	screen.confirm()
	assert_eq(_meta.master_volume, 10, "accept does not change a slider")


func test_each_change_is_saved() -> void:
	var screen: SettingsScreen = _screen()
	screen.move_selection(4)
	screen.change(-1)
	var saved: Node = META_SCRIPT.new()
	saved.save_path = _meta.save_path
	autofree(saved)
	saved.load_save()
	assert_eq(saved.effects_intensity, 90)


func test_toggles_flip_with_accept_and_left_right() -> void:
	var screen: SettingsScreen = _screen()
	screen.move_selection(5)
	screen.confirm()
	assert_true(_meta.reduce_flashes)
	screen.change(1)
	assert_false(_meta.reduce_flashes)
	screen.move_selection(1)
	screen.change(-1)
	assert_false(_meta.slow_motion)


func test_prompt_style_cycles_both_ways() -> void:
	var screen: SettingsScreen = _screen()
	screen.move_selection(7)
	screen.confirm()
	assert_eq(_meta.prompt_style, META_SCRIPT.PromptStyle.KEYBOARD)
	screen.change(1)
	assert_eq(_meta.prompt_style, META_SCRIPT.PromptStyle.XBOX)
	screen.change(-1)
	screen.change(-1)
	screen.change(-1)
	assert_eq(_meta.prompt_style, META_SCRIPT.PromptStyle.PLAYSTATION, "wraps")


func test_the_cursor_wraps() -> void:
	var screen: SettingsScreen = _screen()
	screen.move_selection(-1)
	assert_eq(screen.rows()[screen.cursor], "Back")
	screen.move_selection(1)
	assert_eq(screen.cursor, 0)


func test_back_and_cancel_close_once() -> void:
	var screen: SettingsScreen = _screen()
	watch_signals(screen)
	screen.move_selection(-1)
	screen.change(1)
	assert_signal_not_emitted(screen, "closed", "left/right on Back does nothing")
	screen.confirm()
	screen.back()
	assert_signal_emit_count(screen, "closed", 1)


func test_the_map_opens_settings_and_returns() -> void:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(1)
	await get_tree().process_frame
	await get_tree().process_frame
	(main.current_screen as MapScreen).settings_requested.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(main.current_screen is SettingsScreen)
	main.on_settings_closed()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 0, "nothing on the map changed")
	RunState.reset()
