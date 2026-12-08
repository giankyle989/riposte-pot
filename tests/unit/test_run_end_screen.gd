extends GutTest
## Run end screen (P2.6): shows foes defeated, furthest stop, biggest draw, blade and charms; a
## new run starts only on a fresh press after a delay.

const RUN_END_SCENE: PackedScene = preload("res://scenes/ui/run_end.tscn")
const KATANA: BladeData = preload("res://data/blades/katana.tres")


func before_each() -> void:
	RunState.start_run(7, KATANA)
	var act: ActMapData = ActMapData.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	RunState.act_map = ActMapGenerator.generate(act, rng)


func after_all() -> void:
	RunState.reset()


func _screen(won: bool, slain_by: String) -> RunEndScreen:
	var screen: RunEndScreen = RUN_END_SCENE.instantiate() as RunEndScreen
	screen.setup(won, slain_by)
	add_child_autofree(screen)
	return screen


func _value(screen: RunEndScreen, label: String) -> String:
	for row: PackedStringArray in screen.rows():
		if row[0] == label:
			return row[1]
	fail_test("no row %s" % label)
	return ""


func test_title_names_the_result() -> void:
	assert_eq(_screen(true, "").title(), "Act 1 cleared")
	assert_eq(_screen(false, "Ronin").title(), "Defeated")


func test_slain_by_shows_only_on_a_loss() -> void:
	assert_eq(_screen(false, "Ronin").subtitle(), "Slain by Ronin")
	assert_eq(_screen(true, "Ronin").subtitle(), "")


func test_foes_and_biggest_draw() -> void:
	RunState.foes_defeated = 3
	RunState.biggest_draw = 12345.0
	var screen: RunEndScreen = _screen(false, "Ronin")
	assert_eq(_value(screen, "Foes defeated"), "3")
	assert_eq(_value(screen, "Biggest draw"), NumberFormat.short(12345.0))


func test_no_draw_reads_none() -> void:
	assert_eq(_value(_screen(false, "Ronin"), "Biggest draw"), "none")


func test_furthest_stop_is_the_stop_reached() -> void:
	var columns: int = RunState.act_map.columns.size()
	RunState.map_column = 3
	assert_eq(_value(_screen(false, "Ronin"), "Furthest stop"), "Act 1, stop 4 of %d" % columns)
	RunState.map_column = columns
	assert_eq(
		_value(_screen(true, ""), "Furthest stop"), "Act 1, stop %d of %d" % [columns, columns]
	)


func test_the_boss_counts_as_the_last_stop() -> void:
	var columns: int = RunState.act_map.columns.size()
	RunState.act_map.boss = FoeData.new()
	RunState.map_column = columns
	var total: int = columns + 1
	assert_eq(
		_value(_screen(false, "Boss"), "Furthest stop"), "Act 1, stop %d of %d" % [total, total]
	)
	RunState.map_column = columns + 1
	assert_eq(_value(_screen(true, ""), "Furthest stop"), "Act 1, stop %d of %d" % [total, total])


func test_blade_and_charms() -> void:
	var screen: RunEndScreen = _screen(false, "Ronin")
	assert_eq(_value(screen, "Blade"), KATANA.display_name)
	assert_eq(_value(screen, "Charms"), "none")
	var first: CharmData = CharmData.new()
	first.id = &"koi_scale"
	first.display_name = "Koi Scale"
	var second: CharmData = CharmData.new()
	second.id = &"iron_bell"
	second.display_name = "Iron Bell"
	RunState.charms.add(first)
	RunState.charms.add(second)
	assert_eq(_value(_screen(false, "Ronin"), "Charms"), "Koi Scale, Iron Bell")


func test_restart_waits_for_the_delay() -> void:
	var screen: RunEndScreen = _screen(false, "Ronin")
	watch_signals(screen)
	screen.read_input(RunEndScreen.RESTART_DELAY * 0.5, false, true)
	assert_signal_not_emitted(screen, "restart")
	assert_false(screen.prompt_shown())
	screen.read_input(RunEndScreen.RESTART_DELAY, false, false)
	assert_true(screen.prompt_shown())
	screen.read_input(0.0, true, true)
	assert_signal_emit_count(screen, "restart", 1)
	screen.read_input(0.0, false, true)
	assert_signal_emit_count(screen, "restart", 1, "emits once")


func test_a_held_press_must_be_released_first() -> void:
	var screen: RunEndScreen = _screen(false, "Ronin")
	watch_signals(screen)
	screen.read_input(RunEndScreen.RESTART_DELAY * 2.0, true, true)
	assert_signal_not_emitted(screen, "restart", "held from the duel")
	screen.read_input(0.0, true, true)
	assert_signal_not_emitted(screen, "restart", "still held")
	screen.read_input(0.0, false, false)
	screen.read_input(0.0, true, true)
	assert_signal_emit_count(screen, "restart", 1)
