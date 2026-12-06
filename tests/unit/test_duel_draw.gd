extends DuelTestCase
## Duel rules: draw, overkill gold and duel end (docs/PROJECT_CONTEXT.md, "The draw").


func test_draw_with_no_ki_does_nothing() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	m.press_draw()
	assert_eq(m.state, DuelModel.State.FIGHTING)
	assert_eq(m.take_events().size(), 0)


func test_draw_deals_pot_and_duel_continues() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.1)
	m.take_events()
	m.press_draw()
	assert_eq(m.state, DuelModel.State.DRAWING)
	m.press_parry()
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 0.1 + Tuning.DRAW_DAMAGE_DELAY + 0.001)
	assert_almost_eq(m.foe_hp, 60.0 - 16.0, 0.000001)
	assert_eq(m.ki, 0.0)
	_go_to(m, FIRST_IMPACT + 0.1 + Tuning.DRAW_CINEMATIC_DURATION + 0.001)
	var events: Array[DuelEvent] = m.take_events()
	assert_false(_has(events, DuelEvent.Type.WHIFF), "inputs ignored during the draw")
	assert_false(_has(events, DuelEvent.Type.DODGE))
	assert_true(_has(events, DuelEvent.Type.DRAW_END))
	assert_eq(m.state, DuelModel.State.FIGHTING)
	_go_to(
		m,
		FIRST_IMPACT + 0.1 + Tuning.DRAW_CINEMATIC_DURATION + Tuning.DRAW_NEXT_PHRASE_DELAY - 0.01
	)
	assert_eq(m.strikes.size(), 0, "next phrase waits after the draw")


func test_draw_cancels_far_strikes() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.1)
	m.press_draw()
	_go_to(m, FIRST_IMPACT + 1.5)
	assert_eq(m.hero_hp, 5)


func test_strike_near_impact_still_lands_during_draw() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.4)
	m.press_draw()
	_go_to(m, FIRST_IMPACT + 1.0)
	var events: Array[DuelEvent] = m.take_events()
	assert_true(_has(events, DuelEvent.Type.BUST))
	assert_true(_has(events, DuelEvent.Type.DRAW_CANCELLED))
	assert_false(_has(events, DuelEvent.Type.DRAW_DAMAGE))
	assert_eq(m.hero_hp, 5 - Tuning.BUST_HP_LOSS)
	assert_eq(m.foe_hp, 60.0)
	assert_eq(m.state, DuelModel.State.FIGHTING)


func test_killing_draw_pays_overkill_gold_and_heals() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 10.0), 4)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_true(m.kill_reached())
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	var won: DuelEvent = _first(m.take_events(), DuelEvent.Type.FOE_DEFEATED)
	# excess 16 - 10 = 6; floor(10 * (1 + 6 / 10)) = 16.
	assert_eq(won.gold, 16)
	assert_eq(m.state, DuelModel.State.WON)
	assert_eq(m.hero_hp, 5)


func test_overkill_gold_is_capped() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 1.0))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	var won: DuelEvent = _first(m.take_events(), DuelEvent.Type.FOE_DEFEATED)
	assert_eq(won.gold, Tuning.GOLD_BASE_DUEL * 3)


func test_win_heal_capped_at_max() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 10.0), 5)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	assert_eq(m.hero_hp, 5)


func test_kill_line_reached_only_with_enough_ki() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 20.0))
	assert_false(m.kill_reached(), "no kill line with an empty pot")
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_false(m.kill_reached(), "16 Ki is below 20 HP")
