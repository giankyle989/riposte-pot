extends GutTest
## Charm offers (P2.18): drawn uniformly from the pool, no duplicates, none already held; fewer
## when the pool runs short. The same seed gives the same offer.


func _charm(id: StringName) -> CharmData:
	var charm: CharmData = CharmData.new()
	charm.id = id
	charm.display_name = String(id)
	return charm


func _pool(count: int) -> Array[CharmData]:
	var pool: Array[CharmData] = []
	for i: int in count:
		pool.append(_charm(StringName("c%d" % i)))
	return pool


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _ids(charms: Array[CharmData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for charm: CharmData in charms:
		ids.append(charm.id)
	return ids


func test_offers_count_distinct_charms_from_the_pool() -> void:
	var pool: Array[CharmData] = _pool(12)
	for seed_value: int in 50:
		var offer: Array[CharmData] = OfferDraw.charms(pool, CharmSlots.new(), 3, _rng(seed_value))
		assert_eq(offer.size(), 3)
		var ids: Array[StringName] = _ids(offer)
		for id: StringName in ids:
			assert_eq(ids.count(id), 1, "no duplicates")
			assert_true(_ids(pool).has(id))


func test_never_offers_a_held_charm() -> void:
	var pool: Array[CharmData] = _pool(5)
	var owned: CharmSlots = CharmSlots.new()
	owned.add(pool[0])
	owned.add(pool[3])
	for seed_value: int in 30:
		var ids: Array[StringName] = _ids(OfferDraw.charms(pool, owned, 3, _rng(seed_value)))
		assert_eq(ids.size(), 3)
		assert_false(ids.has(&"c0"))
		assert_false(ids.has(&"c3"))


func test_a_charm_listed_twice_in_the_pool_is_offered_once() -> void:
	var pool: Array[CharmData] = [_charm(&"a"), _charm(&"a"), _charm(&"b")]
	var offer: Array[CharmData] = OfferDraw.charms(pool, CharmSlots.new(), 3, _rng(1))
	assert_eq(offer.size(), 2)
	assert_eq(_ids(offer).count(&"a"), 1)


func test_a_short_pool_offers_what_is_left() -> void:
	var pool: Array[CharmData] = _pool(4)
	var owned: CharmSlots = CharmSlots.new()
	for i: int in 3:
		owned.add(pool[i])
	assert_eq(_ids(OfferDraw.charms(pool, owned, 3, _rng(2))), [&"c3"] as Array[StringName])
	for i: int in 4:
		owned.add(pool[i])
	assert_eq(OfferDraw.charms(pool, owned, 3, _rng(2)).size(), 0)


func test_an_empty_pool_offers_nothing() -> void:
	var pool: Array[CharmData] = []
	assert_eq(OfferDraw.charms(pool, CharmSlots.new(), 3, _rng(1)).size(), 0)


func test_null_entries_are_ignored() -> void:
	var pool: Array[CharmData] = [null, _charm(&"a")]
	assert_eq(
		_ids(OfferDraw.charms(pool, CharmSlots.new(), 3, _rng(1))), [&"a"] as Array[StringName]
	)


func test_same_seed_same_offer() -> void:
	var pool: Array[CharmData] = _pool(12)
	var first: Array[StringName] = _ids(OfferDraw.charms(pool, CharmSlots.new(), 3, _rng(9)))
	assert_eq(_ids(OfferDraw.charms(pool, CharmSlots.new(), 3, _rng(9))), first)


func test_the_draw_is_uniform() -> void:
	# 12 charms, 3 offered: each should appear in about 1/4 of 2400 offers (600).
	var pool: Array[CharmData] = _pool(12)
	var counts: Dictionary = {}
	var rng: RandomNumberGenerator = _rng(3)
	for i: int in 2400:
		for charm: CharmData in OfferDraw.charms(pool, CharmSlots.new(), 3, rng):
			counts[charm.id] = counts.get(charm.id, 0) + 1
	for charm: CharmData in pool:
		assert_between(counts.get(charm.id, 0) as int, 510, 690, String(charm.id))


func test_the_order_does_not_favour_pool_position() -> void:
	# The first offered slot should be any charm, not mostly the first in the pool.
	var pool: Array[CharmData] = _pool(4)
	var first: Dictionary = {}
	var rng: RandomNumberGenerator = _rng(5)
	for i: int in 2000:
		var id: StringName = OfferDraw.charms(pool, CharmSlots.new(), 3, rng)[0].id
		first[id] = first.get(id, 0) + 1
	for charm: CharmData in pool:
		assert_between(first.get(charm.id, 0) as int, 420, 580, String(charm.id))
