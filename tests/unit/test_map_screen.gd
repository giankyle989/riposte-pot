extends GutTest
## Map screen (P2.5): only reachable stops are selectable; up/down moves the cursor; confirm
## emits the chosen lane.

const MAP_SCENE: PackedScene = preload("res://scenes/map.tscn")


func _screen(map: ActMap, column: int, lane: int) -> MapScreen:
	var screen: MapScreen = MAP_SCENE.instantiate() as MapScreen
	screen.setup(map, column, lane, [] as Array[int], "")
	add_child_autofree(screen)
	return screen


func _map() -> ActMap:
	var act: ActMapData = ActMapData.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	return ActMapGenerator.generate(act, rng)


func test_selectable_lanes_are_the_reachable_ones() -> void:
	var map: ActMap = _map()
	assert_eq(_screen(map, 0, -1).selectable, map.next_lanes(0, -1))
	assert_eq(_screen(map, 2, 1).selectable, map.next_lanes(2, 1))


func test_cursor_starts_nearest_the_last_lane() -> void:
	var map: ActMap = _map()
	var screen: MapScreen = _screen(map, 0, -1)
	assert_eq(screen.cursor_lane(), screen.selectable[0], "first stop: top reachable lane")
	for lane: int in map.columns[1].size():
		var from: MapScreen = _screen(map, 2, lane)
		var best: int = from.selectable[0]
		for option: int in from.selectable:
			if absi(option - lane) < absi(best - lane):
				best = option
		assert_eq(from.cursor_lane(), best)


func test_move_selection_clamps_to_the_reachable_lanes() -> void:
	var screen: MapScreen = _screen(_map(), 0, -1)
	screen.move_selection(-1)
	assert_eq(screen.cursor_lane(), screen.selectable.front())
	for i: int in 5:
		screen.move_selection(1)
	assert_eq(screen.cursor_lane(), screen.selectable.back())


func test_confirm_emits_the_cursor_lane_once() -> void:
	var screen: MapScreen = _screen(_map(), 0, -1)
	watch_signals(screen)
	screen.move_selection(1)
	var lane: int = screen.cursor_lane()
	screen.confirm()
	screen.confirm()
	assert_signal_emit_count(screen, "stop_chosen", 1)
	assert_signal_emitted_with_parameters(screen, "stop_chosen", [lane, -1])
