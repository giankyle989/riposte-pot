extends DuelTestCase
## The duel under modifiers (P2.12): effective windows for parry, late hit and the no-panic
## check; parry multipliers; draw_mult on damage and the kill line; gold multipliers.


func _blade(window: float, draw: float, growth: float) -> BladeData:
	var blade: BladeData = BladeData.new()
	blade.window_mult = window
	blade.draw_mult = draw
	blade.ki_growth_mult = growth
	return blade


func _mods(add: float = 0.0, window: float = 1.0) -> DuelModifiers:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.good_window_add = add
	mods.window_mult = window
	return mods


func test_wider_window_turns_a_whiff_into_a_good_parry() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.03))
	_go_to(m, FIRST_IMPACT - 0.16)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_GOOD))


func test_wider_window_delays_the_late_hit() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.03))
	_go_to(m, FIRST_IMPACT + 0.16)
	assert_eq(m.hero_hp, 5, "still parryable at +0.16 s")
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_GOOD))


func test_wider_window_keeps_a_strike_through_the_draw_press() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]), 5, _mods(0.03))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.5 - 0.16)
	m.press_draw()
	var pending: Array[DuelStrike] = m.strikes.filter(
		func(s: DuelStrike) -> bool: return not s.resolved
	)
	assert_eq(pending.size(), 1, "0.16 s out is inside the 0.17 s window, so it still lands")


func test_tighter_blade_window_whiffs_a_base_good_press() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.0, 0.8))
	_go_to(m, FIRST_IMPACT - 0.12)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.WHIFF))


func test_tighter_blade_window_shrinks_the_perfect_window() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.0, 0.8))
	_go_to(m, FIRST_IMPACT - 0.055)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_GOOD))


func test_cursed_parry_banks_more_ki() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(_blade(1.0, 1.0, 1.5), [])
	var m: DuelModel = _model(_foe([[0]]), 5, mods)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_almost_eq(m.ki, 19.0, 0.000001)


func test_draw_mult_scales_damage_and_the_kill_line() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.draw_mult = 2.0
	var m: DuelModel = _model(_foe([[0]], 0.0, 30.0), 5, mods)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_almost_eq(m.draw_damage(), 32.0, 0.000001)
	assert_true(m.kill_reached(), "32 >= 30 only because of the blade")
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_DAMAGE_DELAY + 0.01)
	var hit: DuelEvent = _first(m.take_events(), DuelEvent.Type.DRAW_DAMAGE)
	assert_almost_eq(hit.amount, 32.0, 0.000001)
	assert_eq(m.foe_hp, 0.0)


func test_a_bust_reports_raw_ki_even_with_draw_mult() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.draw_mult = 2.0
	var m: DuelModel = _model(_foe([[0, 0.5]]), 5, mods)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.4)
	m.press_draw()
	_go_to(m, FIRST_IMPACT + 1.0)
	assert_almost_eq(_first(m.take_events(), DuelEvent.Type.BUST).amount, 16.0, 0.000001)


func test_gold_mult_applies_to_the_overkill_reward() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.gold_mult = 2.0
	var m: DuelModel = _model(_foe([[0]], 0.0, 10.0), 5, mods)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	# floor(10 x (1 + 6 / 10)) = 16, then x2.
	assert_eq(_first(m.take_events(), DuelEvent.Type.FOE_DEFEATED).gold, 32)


func test_tighter_blade_window_lands_the_late_hit_sooner() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.0, 0.8))
	_go_to(m, FIRST_IMPACT + 0.12)
	assert_eq(m.hero_hp, 4)


func test_wider_window_still_whiffs_outside_it() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.03))
	_go_to(m, FIRST_IMPACT - 0.18)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.WHIFF))


func test_wider_window_cancels_strikes_beyond_it_at_the_draw() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]), 5, _mods(0.03))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.5 - 0.18)
	m.press_draw()
	assert_eq(m.strikes.filter(func(s: DuelStrike) -> bool: return not s.resolved).size(), 0)


func test_additive_charm_keeps_the_perfect_edge() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _mods(0.03))
	_go_to(m, FIRST_IMPACT - 0.065)
	m.press_parry()
	var events: Array[DuelEvent] = m.take_events()
	assert_true(_has(events, DuelEvent.Type.PARRY_GOOD))
	assert_false(_has(events, DuelEvent.Type.PARRY_PERFECT))


func test_draw_mult_excess_feeds_overkill_gold() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.draw_mult = 2.0
	var m: DuelModel = _model(_foe([[0]], 0.0, 20.0), 5, mods)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	# Damage 32 on 20 HP: excess 12, share 0.6.
	var expected: int = int(floorf(Tuning.GOLD_BASE_DUEL * (1.0 + 0.6) + 1e-9))
	assert_eq(_first(m.take_events(), DuelEvent.Type.FOE_DEFEATED).gold, expected)


func test_cursed_good_parry_banks_more_ki() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(_blade(1.0, 1.0, 1.5), [])
	var m: DuelModel = _model(_foe([[0]]), 5, mods)
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_almost_eq(m.ki, 13.75, 0.000001)
