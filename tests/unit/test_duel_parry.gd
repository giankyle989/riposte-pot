extends DuelTestCase
## Duel rules: parry, Ki and streak (docs/PROJECT_CONTEXT.md, "Parry").


func test_perfect_parry_banks_ki() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_not_null(_first(m.take_events(), DuelEvent.Type.PARRY_PERFECT))
	assert_almost_eq(m.ki, 10.0 * 1.6, 0.000001)
	assert_eq(m.streak, 1)


func test_good_parry_banks_ki() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_GOOD))
	assert_almost_eq(m.ki, 10.0 * 1.25, 0.000001)


func test_late_good_parry_after_impact() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT + 0.1)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.PARRY_GOOD))
	_go_to(m, FIRST_IMPACT + 1.0)
	assert_eq(m.hero_hp, 5)


func test_ki_compounds_across_parries() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.5)
	m.press_parry()
	assert_almost_eq(m.ki, (16.0 + 10.0) * 1.6, 0.000001)


func test_parry_picks_closest_strike() -> void:
	var m: DuelModel = _model(_foe([[0, 0.1]]))
	_go_to(m, FIRST_IMPACT + 0.08)
	m.press_parry()
	var e: DuelEvent = _first(m.take_events(), DuelEvent.Type.PARRY_PERFECT)
	assert_eq(e.strike_id, m.strikes[1].id)
	assert_false(m.strikes[0].resolved)


func test_early_press_whiffs_and_locks() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT - 0.3)
	m.press_parry()
	var whiff: DuelEvent = _first(m.take_events(), DuelEvent.Type.WHIFF)
	assert_eq(whiff.cause, DuelEvent.Cause.EARLY)
	assert_true(m.is_locked())
	_go_to(m, FIRST_IMPACT)
	m.take_events()
	m.press_parry()
	assert_eq(_types(m.take_events()), [DuelEvent.Type.LOCKED] as Array[DuelEvent.Type])
	assert_eq(m.ki, 0.0)


func test_whiff_with_no_strike_is_plain() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, 0.2)
	m.press_parry()
	var whiff: DuelEvent = _first(m.take_events(), DuelEvent.Type.WHIFF)
	assert_eq(whiff.cause, DuelEvent.Cause.NONE)


func test_lockout_ends_after_whiff_lockout() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT - 0.5)
	m.press_parry()
	_go_to(m, FIRST_IMPACT - 0.5 + Tuning.WHIFF_LOCKOUT + 0.01)
	assert_false(m.is_locked())


func test_parrying_red_strike_is_a_hit() -> void:
	var m: DuelModel = _model(_foe([[0]], 1.0))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	var hit: DuelEvent = _first(m.take_events(), DuelEvent.Type.HIT)
	assert_eq(hit.cause, DuelEvent.Cause.RED)
	assert_eq(m.ki, 0.0)
	assert_eq(m.hero_hp, 4)


func test_fifth_perfect_in_streak_triggers_slowmo() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5, 1.0, 1.5, 2.0]]))
	var slowmo: int = 0
	for i: int in 5:
		_go_to(m, FIRST_IMPACT + 0.5 * i)
		m.press_parry()
		if _has(m.take_events(), DuelEvent.Type.SLOWMO):
			slowmo = i + 1
	assert_eq(slowmo, Tuning.PERFECT_SLOWMO_EVERY)
	assert_eq(m.streak, 5)


func test_whiff_resets_streak() -> void:
	var m: DuelModel = _model(_foe([[0, 1.0]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.5)
	m.press_parry()
	assert_eq(m.streak, 0)
