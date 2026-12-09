extends GutTest
## Merchant screen and flow (P2.19): rows for 3 charms, 2 omens, a heal and Leave; buying
## through RunState spends gold; full slots ask which to replace; leaving returns to the map.

const MERCHANT_SCENE: PackedScene = preload("res://scenes/ui/merchant.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func after_each() -> void:
	RunState.reset()


func _charm(id: StringName, price: int) -> CharmData:
	var charm: CharmData = CharmData.new()
	charm.id = id
	charm.display_name = String(id)
	charm.price = price
	return charm


func _omen(id: StringName) -> OmenData:
	var omen: OmenData = OmenData.new()
	omen.id = id
	omen.display_name = String(id)
	return omen


func _stock() -> MerchantStock:
	return MerchantStock.new(
		[_charm(&"a", 40), _charm(&"b", 50), _charm(&"c", 60)] as Array[CharmData],
		[_omen(&"x"), _omen(&"y")] as Array[OmenData]
	)


func _screen(stock: MerchantStock) -> MerchantScreen:
	var screen: MerchantScreen = MERCHANT_SCENE.instantiate() as MerchantScreen
	screen.setup(stock)
	add_child_autofree(screen)
	return screen


func test_rows_list_the_stock_heal_and_leave() -> void:
	var screen: MerchantScreen = _screen(_stock())
	var expected: PackedStringArray = [
		"a  40g", "b  50g", "c  60g", "x  20g", "y  20g", "Heal 1 HP  15g", "Leave"
	]
	assert_eq(screen.rows(), expected)


func test_sold_items_show_sold() -> void:
	var stock: MerchantStock = _stock()
	stock.charm_sold[1] = true
	stock.omen_sold[0] = true
	var rows: PackedStringArray = _screen(stock).rows()
	assert_eq(rows[1], "b  sold")
	assert_eq(rows[3], "x  sold")


func test_confirming_a_charm_asks_to_buy_it() -> void:
	RunState.gold = 100
	var screen: MerchantScreen = _screen(_stock())
	watch_signals(screen)
	screen.move_selection(2)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "buy_charm", [2, -1])


func test_too_little_gold_shows_the_reason_and_asks_nothing() -> void:
	RunState.gold = 45
	var screen: MerchantScreen = _screen(_stock())
	watch_signals(screen)
	screen.move_selection(1)
	screen.confirm()
	assert_signal_not_emitted(screen, "buy_charm")
	assert_eq(screen.message, MerchantStock.POOR)


func test_full_charm_slots_ask_which_to_replace() -> void:
	RunState.gold = 100
	for i: int in Tuning.CHARM_SLOTS:
		RunState.charms.add(_charm(StringName("h%d" % i), 50))
	var screen: MerchantScreen = _screen(_stock())
	watch_signals(screen)
	screen.confirm()
	assert_true(screen.replacing)
	assert_eq(screen.rows()[0], "Replace h0")
	assert_eq(screen.rows()[Tuning.CHARM_SLOTS], "Back")
	screen.move_selection(4)
	screen.confirm()
	assert_signal_emitted_with_parameters(screen, "buy_charm", [0, 4])
	assert_false(screen.replacing)


func test_full_omen_slots_ask_which_to_replace_and_back_returns() -> void:
	RunState.gold = 100
	RunState.omens.add(_omen(&"p"))
	RunState.omens.add(_omen(&"q"))
	var screen: MerchantScreen = _screen(_stock())
	watch_signals(screen)
	screen.move_selection(4)
	screen.confirm()
	assert_eq(screen.rows(), PackedStringArray(["Replace p", "Replace q", "Back"]))
	screen.back()
	assert_false(screen.replacing)
	assert_signal_not_emitted(screen, "buy_omen")


func test_heal_at_full_hp_says_so() -> void:
	RunState.gold = 100
	var screen: MerchantScreen = _screen(_stock())
	watch_signals(screen)
	screen.move_selection(5)
	screen.confirm()
	assert_signal_not_emitted(screen, "buy_heal")
	assert_eq(screen.message, MerchantStock.FULL_HP)
	RunState.hp = 3
	screen.confirm()
	assert_signal_emitted(screen, "buy_heal")


func test_leave_and_cancel_leave_once() -> void:
	var screen: MerchantScreen = _screen(_stock())
	watch_signals(screen)
	screen.move_selection(99)
	screen.confirm()
	screen.back()
	assert_signal_emit_count(screen, "left", 1)


# --- RunState and main flow ---


func test_run_state_buys_spend_gold_and_heal_caps() -> void:
	var stock: MerchantStock = _stock()
	RunState.gold = 100
	RunState.hp = 4
	assert_true(RunState.buy_charm(stock, 0, -1))
	assert_eq(RunState.gold, 60)
	assert_false(RunState.buy_charm(stock, 0, -1), "sold")
	assert_eq(RunState.gold, 60)
	assert_true(RunState.buy_omen(stock, 1, -1))
	assert_eq(RunState.gold, 40)
	assert_true(RunState.buy_heal(stock))
	assert_eq(RunState.hp, 5)
	assert_eq(RunState.gold, 25)
	assert_false(RunState.buy_heal(stock), "HP is full")
	assert_eq(RunState.gold, 25)


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _main_at_merchant(seed_value: int = 1) -> MainFlow:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(seed_value)
	RunState.act_map.columns[0][0].type = MapStop.Type.MERCHANT
	main.on_stop_chosen(0)
	await _settle()
	return main


func test_a_merchant_stop_opens_with_3_charms_and_2_omens() -> void:
	var main: MainFlow = await _main_at_merchant()
	assert_true(main.current_screen is MerchantScreen)
	var stock: MerchantStock = (main.current_screen as MerchantScreen).stock
	assert_eq(stock.charms.size(), Tuning.CHARM_OFFER_SIZE)
	assert_eq(stock.omens.size(), Tuning.OMEN_OFFER_SIZE)


func test_the_same_seed_stocks_the_same() -> void:
	var main: MainFlow = await _main_at_merchant(5)
	var first: MerchantStock = (main.current_screen as MerchantScreen).stock
	var again: MainFlow = await _main_at_merchant(5)
	var second: MerchantStock = (again.current_screen as MerchantScreen).stock
	assert_eq(second.charms, first.charms)
	assert_eq(second.omens, first.omens)


func test_buying_in_the_flow_spends_gold_and_stays_open() -> void:
	var main: MainFlow = await _main_at_merchant()
	RunState.gold = 200
	var screen: MerchantScreen = main.current_screen as MerchantScreen
	var price: int = screen.stock.charms[0].price
	main.on_merchant_buy_charm(0, -1)
	main.on_merchant_buy_omen(0, -1)
	assert_eq(RunState.gold, 200 - price - Tuning.OMEN_PRICE)
	assert_eq(RunState.charms.items, [screen.stock.charms[0]] as Array[CharmData])
	assert_eq(RunState.omens.items.size(), 1)
	await _settle()
	assert_eq(main.current_screen, screen, "the merchant stays open")


func test_leaving_completes_the_stop() -> void:
	var main: MainFlow = await _main_at_merchant()
	main.on_merchant_left()
	await _settle()
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)


func test_stock_rows_carry_their_icon_id() -> void:
	var screen: MerchantScreen = _screen(_stock())
	var icons: Array[StringName] = []
	for i: int in screen.rows().size():
		icons.append(screen.row_icon(i))
	assert_eq(icons, [&"a", &"b", &"c", &"x", &"y", &"", &""] as Array[StringName])
