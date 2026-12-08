extends DuelTestCase
## Numeric charms (P2.14): Perfect x2, Good window +30 ms, Overkill gold x2, Steady Hand
## (good x1.4). Their numbers live in data/charms/*.tres; DuelModifiers.for_build applies them
## (PROJECT_CONTEXT "Modifier rules": a charm's parry multiplier wins, Cursed applies last).

const KATANA: BladeData = preload("res://data/blades/katana.tres")
const PERFECT_EDGE: CharmData = preload("res://data/charms/perfect_edge.tres")
const WIDE_GUARD: CharmData = preload("res://data/charms/wide_guard.tres")
const GILDED_CUT: CharmData = preload("res://data/charms/gilded_cut.tres")
const STEADY_HAND: CharmData = preload("res://data/charms/steady_hand.tres")


func _build(charms: Array[CharmData], blade: BladeData = KATANA) -> DuelModifiers:
	return DuelModifiers.for_build(blade, charms)


func _cursed() -> BladeData:
	var blade: BladeData = BladeData.new()
	blade.ki_growth_mult = 1.5
	return blade


func test_charm_data_values() -> void:
	assert_eq(PERFECT_EDGE.perfect_mult, 2.0)
	assert_almost_eq(WIDE_GUARD.good_window_add, 0.03, 0.000001)
	assert_eq(GILDED_CUT.gold_mult, 2.0)
	assert_eq(STEADY_HAND.good_mult, 1.4)


func test_charms_have_ids_names_and_prices_in_range() -> void:
	for charm: CharmData in [PERFECT_EDGE, WIDE_GUARD, GILDED_CUT, STEADY_HAND]:
		assert_ne(charm.id, &"")
		assert_ne(charm.display_name, "")
		assert_ne(charm.description, "")
		assert_between(charm.price, 40, 60)


func test_a_plain_charm_changes_nothing() -> void:
	var mods: DuelModifiers = _build([CharmData.new()])
	assert_eq(mods.good_window(), Tuning.PARRY_GOOD_WINDOW)
	assert_eq(mods.parry_mult(false), Tuning.PARRY_GOOD_MULT)
	assert_eq(mods.parry_mult(true), Tuning.PARRY_PERFECT_MULT)
	assert_eq(mods.gold_mult, 1.0)


func test_perfect_edge_makes_perfects_x2() -> void:
	var mods: DuelModifiers = _build([PERFECT_EDGE])
	assert_eq(mods.parry_mult(true), 2.0)
	assert_eq(mods.parry_mult(false), Tuning.PARRY_GOOD_MULT)


func test_perfect_edge_with_cursed_gives_2_5() -> void:
	assert_almost_eq(_build([PERFECT_EDGE], _cursed()).parry_mult(true), 2.5, 0.000001)


func test_steady_hand_makes_goods_x1_4() -> void:
	var mods: DuelModifiers = _build([STEADY_HAND])
	assert_almost_eq(mods.parry_mult(false), 1.4, 0.000001)
	assert_eq(mods.parry_mult(true), Tuning.PARRY_PERFECT_MULT)


func test_steady_hand_with_cursed_gives_1_6() -> void:
	assert_almost_eq(_build([STEADY_HAND], _cursed()).parry_mult(false), 1.6, 0.000001)


func test_wide_guard_widens_only_the_good_window() -> void:
	var mods: DuelModifiers = _build([WIDE_GUARD])
	assert_almost_eq(mods.good_window(), 0.17, 0.000001)
	assert_almost_eq(mods.perfect_window(), Tuning.PARRY_PERFECT_WINDOW, 0.000001)


func test_wide_guard_then_a_tight_blade() -> void:
	var blade: BladeData = BladeData.new()
	blade.window_mult = 0.8
	assert_almost_eq(_build([WIDE_GUARD], blade).good_window(), 0.136, 0.000001)


func test_window_adds_stack() -> void:
	var other: CharmData = CharmData.new()
	other.good_window_add = 0.02
	assert_almost_eq(_build([WIDE_GUARD, other]).good_window(), 0.19, 0.000001)


func test_gilded_cut_doubles_the_whole_reward() -> void:
	var mods: DuelModifiers = _build([GILDED_CUT])
	# Ronin example: floor(10 x 1.667 x 2) = 33 (not floor(16.67) x 2 = 32).
	assert_eq(mods.overkill_gold(FoeData.Rank.REGULAR, 40.0, 60.0), 33)


func test_gold_mults_multiply() -> void:
	var other: CharmData = CharmData.new()
	other.gold_mult = 1.5
	assert_eq(_build([GILDED_CUT, other]).gold(10.0), 30)


func test_all_four_together() -> void:
	var mods: DuelModifiers = _build([PERFECT_EDGE, WIDE_GUARD, GILDED_CUT, STEADY_HAND])
	assert_eq(mods.parry_mult(true), 2.0)
	assert_almost_eq(mods.parry_mult(false), 1.4, 0.000001)
	assert_almost_eq(mods.good_window(), 0.17, 0.000001)
	assert_eq(mods.gold(10.0), 20)


func test_perfect_edge_in_a_duel() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _build([PERFECT_EDGE]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_PERFECT))
	assert_almost_eq(m.ki, 20.0, 0.000001)


func test_larger_parry_override_wins_in_any_order() -> void:
	var a: CharmData = CharmData.new()
	a.perfect_mult = 2.0
	a.good_mult = 1.4
	var b: CharmData = CharmData.new()
	b.perfect_mult = 3.0
	b.good_mult = 1.3
	for order: Array[CharmData] in [[a, b] as Array[CharmData], [b, a] as Array[CharmData]]:
		var mods: DuelModifiers = _build(order)
		assert_eq(mods.parry_mult(true), 3.0)
		assert_almost_eq(mods.parry_mult(false), 1.4, 0.000001)


func test_no_blade_and_no_charms_is_the_base() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(null, [])
	assert_eq(mods.good_window(), Tuning.PARRY_GOOD_WINDOW)
	assert_eq(mods.parry_mult(false), Tuning.PARRY_GOOD_MULT)
	assert_eq(mods.parry_mult(true), Tuning.PARRY_PERFECT_MULT)
	assert_eq(mods.gold_mult, 1.0)


func test_steady_hand_in_a_duel() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _build([STEADY_HAND]))
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_GOOD))
	assert_almost_eq(m.ki, 14.0, 0.000001)


func test_gilded_cut_on_a_killing_draw() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 10.0), 5, _build([GILDED_CUT]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	# Ki 16 on 10 HP: excess 6, share 0.6; floor(10 x 1.6 x 2) = 32.
	assert_eq(_first(m.take_events(), DuelEvent.Type.FOE_DEFEATED).gold, 32)
