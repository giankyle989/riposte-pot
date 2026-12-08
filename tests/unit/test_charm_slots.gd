extends GutTest
## Charm slots (P2.13): up to Tuning.CHARM_SLOTS charms; when full, a new charm replaces one
## or is skipped. No charm is held twice.


func _charm(id: StringName) -> CharmData:
	var charm: CharmData = CharmData.new()
	charm.id = id
	charm.display_name = String(id)
	return charm


func _full() -> CharmSlots:
	var slots: CharmSlots = CharmSlots.new()
	for i: int in Tuning.CHARM_SLOTS:
		slots.add(_charm(StringName("c%d" % i)))
	return slots


func test_five_slots() -> void:
	assert_eq(Tuning.CHARM_SLOTS, 5)


func test_starts_empty() -> void:
	var slots: CharmSlots = CharmSlots.new()
	assert_eq(slots.items.size(), 0)
	assert_false(slots.is_full())


func test_add_fills_in_order() -> void:
	var slots: CharmSlots = CharmSlots.new()
	assert_true(slots.add(_charm(&"a")))
	assert_true(slots.add(_charm(&"b")))
	assert_eq(slots.items.map(func(c: CharmData) -> StringName: return c.id), [&"a", &"b"])


func test_full_at_five() -> void:
	var slots: CharmSlots = _full()
	assert_eq(slots.items.size(), 5)
	assert_true(slots.is_full())


func test_add_when_full_is_refused() -> void:
	var slots: CharmSlots = _full()
	assert_false(slots.add(_charm(&"new")))
	assert_eq(slots.items.size(), 5)
	assert_false(slots.has(&"new"))


func test_duplicate_is_refused() -> void:
	var slots: CharmSlots = CharmSlots.new()
	slots.add(_charm(&"a"))
	assert_false(slots.add(_charm(&"a")))
	assert_eq(slots.items.size(), 1)


func test_null_is_refused() -> void:
	var slots: CharmSlots = CharmSlots.new()
	assert_false(slots.add(null))
	assert_eq(slots.items.size(), 0)


func test_replace_swaps_one_slot_and_returns_the_old_charm() -> void:
	var slots: CharmSlots = _full()
	var old: CharmData = slots.replace(2, _charm(&"new"))
	assert_eq(old.id, &"c2")
	assert_eq(slots.items[2].id, &"new")
	assert_eq(slots.items.size(), 5)
	assert_false(slots.has(&"c2"))


func test_replace_refuses_a_bad_index() -> void:
	var slots: CharmSlots = _full()
	assert_null(slots.replace(-1, _charm(&"new")))
	assert_null(slots.replace(5, _charm(&"new")))
	assert_false(slots.has(&"new"))


func test_replace_refuses_a_charm_held_in_another_slot() -> void:
	var slots: CharmSlots = _full()
	assert_null(slots.replace(0, _charm(&"c3")))
	assert_eq(slots.items[0].id, &"c0")


func test_replace_refuses_null() -> void:
	var slots: CharmSlots = _full()
	assert_null(slots.replace(0, null))
	assert_eq(slots.items[0].id, &"c0")


func test_skip_leaves_the_slots_alone() -> void:
	var slots: CharmSlots = _full()
	var before: Array[CharmData] = slots.items.duplicate()
	# Skipping an offer is not calling add or replace.
	assert_false(slots.add(_charm(&"new")))
	assert_eq(slots.items, before)


func test_run_reset_empties_the_slots() -> void:
	RunState.charms.add(_charm(&"a"))
	RunState.reset()
	assert_eq(RunState.charms.items.size(), 0)


func test_replace_same_charm_in_its_own_slot_is_allowed() -> void:
	var slots: CharmSlots = _full()
	var fresh: CharmData = _charm(&"c2")
	assert_eq(slots.replace(2, fresh).id, &"c2")
	assert_same(slots.items[2], fresh)
	assert_eq(slots.items.size(), 5)


func test_replace_cannot_grow_the_slots() -> void:
	var slots: CharmSlots = CharmSlots.new()
	assert_null(slots.replace(0, _charm(&"a")))
	slots.add(_charm(&"a"))
	slots.add(_charm(&"b"))
	assert_null(slots.replace(2, _charm(&"c")))
	assert_eq(slots.items.size(), 2)


func test_refused_replace_changes_nothing() -> void:
	var slots: CharmSlots = _full()
	var before: Array[CharmData] = slots.items.duplicate()
	slots.replace(9, _charm(&"new"))
	slots.replace(1, _charm(&"c4"))
	slots.replace(1, null)
	assert_eq(slots.items, before)


func test_after_replace_ids_stay_unique() -> void:
	var slots: CharmSlots = _full()
	slots.replace(0, _charm(&"new"))
	assert_false(slots.add(_charm(&"new")))
	assert_false(slots.has(&"c0"))
