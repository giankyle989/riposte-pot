extends GutTest
## Merchant stock (P2.19): 3 charms and 2 omens drawn once, no restock; charms cost their price,
## omens Tuning.OMEN_PRICE, a heal Tuning.HEAL_PRICE for Tuning.HEAL_HP (unlimited, not past
## max HP). A refused buy (sold, bad index, too little gold, slots refuse) costs nothing (-1).


func _charm(id: StringName, price: int = 50) -> CharmData:
	var charm: CharmData = CharmData.new()
	charm.id = id
	charm.price = price
	return charm


func _omen(id: StringName) -> OmenData:
	var omen: OmenData = OmenData.new()
	omen.id = id
	return omen


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _stock() -> MerchantStock:
	return MerchantStock.new(
		[_charm(&"a", 40), _charm(&"b", 60)] as Array[CharmData],
		[_omen(&"x"), _omen(&"y")] as Array[OmenData]
	)


func _omen_ids(omens: Array[OmenData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for omen: OmenData in omens:
		ids.append(omen.id)
	return ids


# --- Omen draw ---


func test_omens_are_distinct_and_may_already_be_held() -> void:
	var pool: Array[OmenData] = [_omen(&"w"), _omen(&"x"), _omen(&"y"), _omen(&"z")]
	for seed_value: int in 40:
		var ids: Array[StringName] = _omen_ids(OfferDraw.omens(pool, 2, _rng(seed_value)))
		assert_eq(ids.size(), 2)
		assert_ne(ids[0], ids[1])


func test_omen_pool_repeats_nulls_and_short_pools() -> void:
	var pool: Array[OmenData] = [null, _omen(&"x"), _omen(&"x")]
	assert_eq(_omen_ids(OfferDraw.omens(pool, 2, _rng(1))), [&"x"] as Array[StringName])
	assert_eq(OfferDraw.omens([] as Array[OmenData], 2, _rng(1)).size(), 0)


func test_omen_draw_is_uniform() -> void:
	# 4 omens, 2 offered: each in about half of 2000 offers.
	var pool: Array[OmenData] = [_omen(&"w"), _omen(&"x"), _omen(&"y"), _omen(&"z")]
	var counts: Dictionary = {}
	var rng: RandomNumberGenerator = _rng(3)
	for i: int in 2000:
		for omen: OmenData in OfferDraw.omens(pool, 2, rng):
			counts[omen.id] = counts.get(omen.id, 0) + 1
	for omen: OmenData in pool:
		assert_between(counts.get(omen.id, 0) as int, 900, 1100, String(omen.id))


# --- Charms ---


func test_buying_a_charm_adds_it_and_costs_its_price() -> void:
	var stock: MerchantStock = _stock()
	var slots: CharmSlots = CharmSlots.new()
	assert_eq(stock.buy_charm(1, slots, -1, 60), 60)
	assert_eq(slots.items, [stock.charms[1]] as Array[CharmData])
	assert_true(stock.charm_sold[1])


func test_a_sold_charm_cannot_be_bought_again() -> void:
	var stock: MerchantStock = _stock()
	var slots: CharmSlots = CharmSlots.new()
	stock.buy_charm(0, slots, -1, 100)
	slots.items.clear()
	assert_eq(stock.buy_charm(0, slots, -1, 100), -1, "no restock")
	assert_eq(slots.items.size(), 0)


func test_too_little_gold_buys_nothing() -> void:
	var stock: MerchantStock = _stock()
	var slots: CharmSlots = CharmSlots.new()
	assert_eq(stock.buy_charm(1, slots, -1, 59), -1)
	assert_eq(slots.items.size(), 0)
	assert_false(stock.charm_sold[1])
	assert_false(stock.can_buy_charm(1, 59))
	assert_true(stock.can_buy_charm(1, 60))


func test_bad_indexes_buy_nothing() -> void:
	var stock: MerchantStock = _stock()
	assert_eq(stock.buy_charm(-1, CharmSlots.new(), -1, 999), -1)
	assert_eq(stock.buy_charm(2, CharmSlots.new(), -1, 999), -1)
	assert_eq(stock.buy_omen(5, OmenSlots.new(), -1, 999), -1)


func test_full_charm_slots_need_a_replace() -> void:
	var stock: MerchantStock = _stock()
	var slots: CharmSlots = CharmSlots.new()
	for i: int in Tuning.CHARM_SLOTS:
		slots.add(_charm(StringName("h%d" % i)))
	assert_eq(stock.buy_charm(0, slots, -1, 100), -1, "full: add is refused")
	assert_false(stock.charm_sold[0])
	assert_eq(stock.buy_charm(0, slots, 2, 100), 40)
	assert_eq(slots.items[2], stock.charms[0])


func test_a_refused_replace_costs_nothing() -> void:
	var stock: MerchantStock = _stock()
	var slots: CharmSlots = CharmSlots.new()
	slots.add(_charm(&"h"))
	assert_eq(stock.buy_charm(0, slots, 7, 100), -1)
	assert_false(stock.charm_sold[0])


# --- Omens ---


func test_buying_an_omen_costs_the_omen_price() -> void:
	var stock: MerchantStock = _stock()
	var slots: OmenSlots = OmenSlots.new()
	assert_eq(stock.buy_omen(0, slots, -1, Tuning.OMEN_PRICE), Tuning.OMEN_PRICE)
	assert_eq(slots.items, [stock.omens[0]] as Array[OmenData])
	assert_eq(stock.buy_omen(0, slots, -1, 999), -1, "sold")
	assert_eq(stock.buy_omen(1, slots, -1, Tuning.OMEN_PRICE - 1), -1, "too little gold")


func test_full_omen_slots_need_a_replace() -> void:
	var stock: MerchantStock = _stock()
	var slots: OmenSlots = OmenSlots.new()
	slots.add(_omen(&"p"))
	slots.add(_omen(&"q"))
	assert_eq(stock.buy_omen(1, slots, -1, 100), -1)
	assert_eq(stock.buy_omen(1, slots, 0, 100), Tuning.OMEN_PRICE)
	assert_eq(_omen_ids(slots.items), [&"y", &"q"] as Array[StringName])


# --- Heals ---


func test_heals_are_unlimited_until_max_hp() -> void:
	var stock: MerchantStock = _stock()
	assert_eq(stock.buy_heal(Tuning.HEAL_PRICE, 3, 5), Tuning.HEAL_PRICE)
	assert_eq(stock.buy_heal(Tuning.HEAL_PRICE, 4, 5), Tuning.HEAL_PRICE, "no restock limit")
	assert_eq(stock.buy_heal(999, 5, 5), -1, "HP is full")
	assert_eq(stock.buy_heal(Tuning.HEAL_PRICE - 1, 3, 5), -1, "too little gold")
	assert_true(stock.can_heal(Tuning.HEAL_PRICE, 4, 5))
	assert_false(stock.can_heal(Tuning.HEAL_PRICE, 5, 5))


func test_prices_match_project_context() -> void:
	assert_eq(Tuning.OMEN_PRICE, 20)
	assert_eq(Tuning.HEAL_PRICE, 15)
	assert_eq(Tuning.HEAL_HP, 1)
	assert_eq(Tuning.OMEN_OFFER_SIZE, 2)
	var pools: RewardPools = load("res://data/pools/base_pools.tres") as RewardPools
	assert_eq(pools.omens.size(), 4)
	for charm: CharmData in pools.charms:
		assert_between(charm.price, 40, 60, String(charm.id))
