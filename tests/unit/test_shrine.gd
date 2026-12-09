extends GutTest
## Shrine (P2.18): choose 1 of 3 offered charms or skip; with full slots, choose a charm to
## replace or go back. The screen only reports the choice; MainFlow applies it.

const SHRINE_SCENE: PackedScene = preload("res://scenes/ui/shrine.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const POOLS: RewardPools = preload("res://data/pools/base_pools.tres")


func after_each() -> void:
	RunState.reset()


func _charm(id: StringName) -> CharmData:
	var charm: CharmData = CharmData.new()
	charm.id = id
	charm.display_name = String(id)
	return charm


func _offer() -> Array[CharmData]:
	return [_charm(&"a"), _charm(&"b"), _charm(&"c")]


func _screen(offer: Array[CharmData], held: CharmSlots) -> ShrineScreen:
	var screen: ShrineScreen = SHRINE_SCENE.instantiate() as ShrineScreen
	screen.setup(offer, held)
	add_child_autofree(screen)
	return screen


func _full_slots() -> CharmSlots:
	var held: CharmSlots = CharmSlots.new()
	for i: int in Tuning.CHARM_SLOTS:
		held.add(_charm(StringName("h%d" % i)))
	return held


func test_the_base_pool_holds_the_12_charms_once_each() -> void:
	var ids: Array[StringName] = []
	for charm: CharmData in POOLS.charms:
		assert_not_null(charm)
		assert_false(ids.has(charm.id), "unique ids")
		ids.append(charm.id)
	assert_eq(ids.size(), 12)


func test_rows_are_the_offer_then_skip() -> void:
	var screen: ShrineScreen = _screen(_offer(), CharmSlots.new())
	assert_eq(screen.rows(), PackedStringArray(["a", "b", "c", "Skip"]))


func test_taking_a_charm_with_room_adds_it() -> void:
	var offer: Array[CharmData] = _offer()
	var screen: ShrineScreen = _screen(offer, CharmSlots.new())
	watch_signals(screen)
	screen.move_selection(1)
	screen.confirm()
	screen.confirm()
	assert_signal_emit_count(screen, "finished", 1)
	assert_signal_emitted_with_parameters(screen, "finished", [offer[1], -1])


func test_skip_sends_no_charm() -> void:
	var screen: ShrineScreen = _screen(_offer(), CharmSlots.new())
	watch_signals(screen)
	screen.move_selection(3)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "finished", [null, -1])


func test_cancel_skips_from_the_offer() -> void:
	var screen: ShrineScreen = _screen(_offer(), CharmSlots.new())
	watch_signals(screen)
	screen.back()
	assert_signal_emitted_with_parameters(screen, "finished", [null, -1])


func test_full_slots_ask_which_charm_to_replace() -> void:
	var offer: Array[CharmData] = _offer()
	var screen: ShrineScreen = _screen(offer, _full_slots())
	watch_signals(screen)
	screen.move_selection(2)
	screen.confirm()
	assert_signal_not_emitted(screen, "finished")
	assert_true(screen.replacing)
	assert_eq(screen.rows().size(), Tuning.CHARM_SLOTS + 1)
	assert_eq(screen.rows()[0], "Replace h0")
	assert_eq(screen.rows()[Tuning.CHARM_SLOTS], "Back")
	screen.move_selection(3)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "finished", [offer[2], 3])


func test_back_returns_to_the_offer() -> void:
	var screen: ShrineScreen = _screen(_offer(), _full_slots())
	watch_signals(screen)
	screen.confirm()
	screen.back()
	assert_false(screen.replacing)
	assert_eq(screen.rows()[0], "a")
	screen.confirm()
	screen.move_selection(99)
	screen.confirm()
	assert_false(screen.replacing, "the Back row also returns")
	assert_signal_not_emitted(screen, "finished")


# --- Main flow ---


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## A main on seed 1's run with its first stop turned into a shrine; returns [main, lane 0].
func _main_at_shrine() -> Array:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(1)
	RunState.act_map.columns[0][0].type = MapStop.Type.SHRINE
	return [main, 0]


func test_a_shrine_stop_opens_the_shrine_with_three_new_charms() -> void:
	var found: Array = _main_at_shrine()
	var main: MainFlow = found[0]
	main.on_stop_chosen(found[1])
	await _settle()
	assert_true(main.current_screen is ShrineScreen)
	var shrine: ShrineScreen = main.current_screen as ShrineScreen
	assert_eq(shrine.offer.size(), Tuning.CHARM_OFFER_SIZE)


func test_the_same_seed_offers_the_same_charms() -> void:
	var found: Array = _main_at_shrine()
	var main: MainFlow = found[0]
	var seed_value: int = RunState.run_seed
	main.on_stop_chosen(found[1])
	await _settle()
	var first: Array[CharmData] = (main.current_screen as ShrineScreen).offer
	main.start_run(seed_value)
	RunState.act_map.columns[0][0].type = MapStop.Type.SHRINE
	main.on_stop_chosen(found[1])
	await _settle()
	assert_eq((main.current_screen as ShrineScreen).offer, first)


func test_taking_a_charm_adds_it_and_returns_to_the_map() -> void:
	var found: Array = _main_at_shrine()
	var main: MainFlow = found[0]
	main.on_stop_chosen(found[1])
	await _settle()
	var charm: CharmData = (main.current_screen as ShrineScreen).offer[0]
	main.on_shrine_finished(charm, -1)
	await _settle()
	assert_eq(RunState.charms.items, [charm] as Array[CharmData])
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)
	assert_eq(RunState.map_path.back(), found[1])


func test_replacing_swaps_the_slot() -> void:
	var found: Array = _main_at_shrine()
	var main: MainFlow = found[0]
	RunState.charms = _full_slots()
	main.on_stop_chosen(found[1])
	await _settle()
	var charm: CharmData = (main.current_screen as ShrineScreen).offer[0]
	main.on_shrine_finished(charm, 2)
	await _settle()
	assert_eq(RunState.charms.items[2], charm)
	assert_eq(RunState.charms.items.size(), Tuning.CHARM_SLOTS)


func test_skipping_keeps_the_charms() -> void:
	var found: Array = _main_at_shrine()
	var main: MainFlow = found[0]
	main.on_stop_chosen(found[1])
	await _settle()
	main.on_shrine_finished(null, -1)
	await _settle()
	assert_eq(RunState.charms.items.size(), 0)
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)


func test_an_empty_pool_passes_the_shrine_with_a_notice() -> void:
	var found: Array = _main_at_shrine()
	var main: MainFlow = found[0]
	main.pools = RewardPools.new()
	main.on_stop_chosen(found[1])
	await _settle()
	assert_true(main.current_screen is MapScreen)
	assert_ne((main.current_screen as MapScreen).notice, "")
	assert_eq(RunState.map_column, 1)


func test_offered_charm_rows_carry_their_icon_id() -> void:
	var screen: ShrineScreen = _screen(_offer(), CharmSlots.new())
	var icons: Array[StringName] = []
	for i: int in screen.rows().size():
		icons.append(screen.row_icon(i))
	assert_eq(icons, [&"a", &"b", &"c", &""] as Array[StringName])
