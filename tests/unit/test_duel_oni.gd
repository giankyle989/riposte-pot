extends DuelTestCase
## Oni Brute (P2.9): a bust costs FoeData.bust_hp_loss = 3 HP instead of 2. A hit with no Ki
## still costs 1. Strikes deal 10 x 1.6^3 x 1.4 = 57.344.

const ONI: FoeData = preload("res://data/foes/oni_brute.tres")
const ACT1: ActMapData = preload("res://data/acts/act1.tres")


func _oni(phrases: Array, red: float = 0.0) -> FoeData:
	var foe: FoeData = _foe(phrases, red, 4000.0)
	foe.bust_hp_loss = 3
	return foe


## Parry the first strike, let the second pass: a late bust.
func _bust_late(m: DuelModel, first_impact: float) -> Array[DuelEvent]:
	_go_to(m, first_impact)
	m.press_parry()
	_go_to(m, first_impact + 0.5 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	return m.take_events()


func test_default_bust_loss_matches_tuning() -> void:
	assert_eq(FoeData.new().bust_hp_loss, Tuning.BUST_HP_LOSS)


func test_late_bust_costs_three() -> void:
	var m: DuelModel = _model(_oni([[0, 0.5]]))
	var bust: DuelEvent = _first(_bust_late(m, FIRST_IMPACT), DuelEvent.Type.BUST)
	assert_eq(m.hero_hp, 2)
	assert_eq(bust.hp_lost, 3)
	assert_almost_eq(bust.amount, 16.0, 0.000001, "amount is still the Ki lost")


func test_red_parry_bust_costs_three() -> void:
	var foe: FoeData = _oni([[0]])
	var m: DuelModel = _model(foe)
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	m.take_events()
	# Red is rolled at phrase start, so every strike of the next phrase is red.
	foe.red_chance = 1.0
	_go_to(m, FIRST_IMPACT + 5.0 + LEAD - 0.01)
	m.press_parry()
	var bust: DuelEvent = _first(m.take_events(), DuelEvent.Type.BUST)
	assert_eq(bust.cause, DuelEvent.Cause.RED)
	assert_eq(bust.hp_lost, 3)
	assert_eq(m.hero_hp, 2)


func test_bust_during_the_draw_window_costs_three() -> void:
	var m: DuelModel = _model(_oni([[0, 0.5]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.4)
	m.press_draw()
	_go_to(m, FIRST_IMPACT + 1.0)
	var bust: DuelEvent = _first(m.take_events(), DuelEvent.Type.BUST)
	assert_eq(bust.hp_lost, 3)
	assert_almost_eq(bust.amount, 16.0, 0.000001, "amount is the draw pot")
	assert_eq(m.state, DuelModel.State.FIGHTING, "draw cancelled")
	assert_eq(m.hero_hp, 2)


func test_hit_with_no_ki_still_costs_one() -> void:
	var m: DuelModel = _model(_oni([[0]]))
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	var hit: DuelEvent = _first(m.take_events(), DuelEvent.Type.HIT)
	assert_eq(hit.hp_lost, Tuning.HIT_HP_LOSS)
	assert_eq(m.hero_hp, 5 - Tuning.HIT_HP_LOSS)


func test_two_busts_from_full_lose_the_duel() -> void:
	var m: DuelModel = _model(_oni([[0, 0.5]]))
	_bust_late(m, FIRST_IMPACT)
	assert_eq(m.hero_hp, 2)
	var next_impact: float = FIRST_IMPACT + 0.5 + 5.0 + LEAD
	var events: Array[DuelEvent] = _bust_late(m, next_impact)
	assert_true(_has(events, DuelEvent.Type.HERO_DEFEATED))
	assert_eq(m.hero_hp, 0, "HP floors at 0")
	assert_eq(m.state, DuelModel.State.LOST)


func test_one_bust_at_three_hp_kills() -> void:
	var m: DuelModel = _model(_oni([[0, 0.5]]), 3)
	_bust_late(m, FIRST_IMPACT)
	assert_eq(m.hero_hp, 0)
	assert_eq(m.state, DuelModel.State.LOST)


func test_hit_with_no_ki_at_one_hp_loses() -> void:
	var m: DuelModel = _model(_oni([[0]]), 1)
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_true(_has(m.take_events(), DuelEvent.Type.HERO_DEFEATED))
	assert_eq(m.hero_hp, 0)
	assert_eq(m.state, DuelModel.State.LOST)


func test_other_foes_bust_for_two() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]))
	var bust: DuelEvent = _first(_bust_late(m, FIRST_IMPACT), DuelEvent.Type.BUST)
	assert_eq(bust.hp_lost, Tuning.BUST_HP_LOSS)
	assert_eq(m.hero_hp, 5 - Tuning.BUST_HP_LOSS)


func test_oni_resource() -> void:
	assert_eq(ONI.display_name, "Oni Brute")
	assert_eq(ONI.foe_index, 3)
	assert_eq(ONI.rank, FoeData.Rank.REGULAR)
	assert_eq(ONI.hp, 4000.0)
	assert_eq([ONI.gap_min, ONI.gap_max, ONI.lead], [0.75, 1.15, 0.9])
	assert_eq(ONI.phrases.size(), 3)
	assert_eq(ONI.phrases[0], PackedFloat64Array([0]))
	assert_eq(ONI.phrases[1], PackedFloat64Array([0, 0.5]))
	assert_eq(ONI.phrases[2], PackedFloat64Array([0, 0.24, 0.48]))
	assert_eq(ONI.red_chance, 0.18)
	assert_eq(ONI.strike_scale, 1.4)
	assert_eq(ONI.bust_hp_loss, 3)
	assert_eq(ONI.whiff_pot_mult, 1.0)


func test_oni_strike_damage() -> void:
	var m: DuelModel = _model(ONI)
	_go_to(m, Tuning.DUEL_FIRST_PHRASE_DELAY + 0.01)
	assert_almost_eq(m.strikes[0].damage, 57.344, 0.000001)


func test_oni_joins_act1_fourth() -> void:
	assert_eq(ACT1.duel_foes.size(), 4)
	assert_eq(ACT1.duel_foes[3], ONI)
