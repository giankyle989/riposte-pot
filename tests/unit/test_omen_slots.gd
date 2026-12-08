extends GutTest
## Omen slots (P2.17): hold at most Tuning.OMEN_SLOTS omens; a third needs a replace (or a
## skip). Omens are consumables, so the same omen may be held twice. One omen is armed on the
## map before a duel and used up when that duel starts.


func _omen(id: StringName) -> OmenData:
	var omen: OmenData = OmenData.new()
	omen.id = id
	return omen


func after_each() -> void:
	RunState.reset()


func test_two_slots() -> void:
	assert_eq(Tuning.OMEN_SLOTS, 2)


func test_add_until_full() -> void:
	var slots: OmenSlots = OmenSlots.new()
	assert_true(slots.add(_omen(&"a")))
	assert_false(slots.is_full())
	assert_true(slots.add(_omen(&"b")))
	assert_true(slots.is_full())
	assert_false(slots.add(_omen(&"c")))
	assert_eq(slots.items.size(), 2)


func test_duplicates_are_allowed() -> void:
	var slots: OmenSlots = OmenSlots.new()
	assert_true(slots.add(_omen(&"a")))
	assert_true(slots.add(_omen(&"a")))


func test_null_is_refused() -> void:
	assert_false(OmenSlots.new().add(null))


func test_replace_discards_one() -> void:
	var slots: OmenSlots = OmenSlots.new()
	slots.add(_omen(&"a"))
	slots.add(_omen(&"b"))
	assert_eq(slots.replace(0, _omen(&"c")).id, &"a")
	assert_eq(slots.items[0].id, &"c")
	assert_eq(slots.items.size(), 2)


func test_replace_refuses_bad_input() -> void:
	var slots: OmenSlots = OmenSlots.new()
	slots.add(_omen(&"a"))
	assert_null(slots.replace(1, _omen(&"c")))
	assert_null(slots.replace(-1, _omen(&"c")))
	assert_null(slots.replace(0, null))
	assert_eq(slots.items[0].id, &"a")


func test_remove_takes_one_out() -> void:
	var slots: OmenSlots = OmenSlots.new()
	slots.add(_omen(&"a"))
	slots.add(_omen(&"b"))
	assert_eq(slots.remove(0).id, &"a")
	assert_eq(slots.items.size(), 1)
	assert_eq(slots.items[0].id, &"b")
	assert_null(slots.remove(3))


func test_arm_moves_an_omen_out_of_the_slots() -> void:
	RunState.omens.add(_omen(&"a"))
	assert_true(RunState.arm_omen(0))
	assert_eq(RunState.armed_omen.id, &"a")
	assert_eq(RunState.omens.items.size(), 0)


func test_only_one_omen_armed_at_a_time() -> void:
	RunState.omens.add(_omen(&"a"))
	RunState.omens.add(_omen(&"b"))
	RunState.arm_omen(0)
	assert_false(RunState.arm_omen(0))
	assert_eq(RunState.omens.items.size(), 1)


func test_arming_a_bad_index_does_nothing() -> void:
	assert_false(RunState.arm_omen(0))
	assert_null(RunState.armed_omen)


func test_take_armed_uses_it_up() -> void:
	RunState.omens.add(_omen(&"a"))
	RunState.arm_omen(0)
	assert_eq(RunState.take_armed_omen().id, &"a")
	assert_null(RunState.armed_omen)
	assert_null(RunState.take_armed_omen())


func test_reset_clears_omens() -> void:
	RunState.omens.add(_omen(&"a"))
	RunState.arm_omen(0)
	RunState.omens.add(_omen(&"b"))
	RunState.reset()
	assert_eq(RunState.omens.items.size(), 0)
	assert_null(RunState.armed_omen)
