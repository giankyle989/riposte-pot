extends DuelTestCase
## Masked Duelist twist (P2.7): a whiff halves the pot (FoeData.whiff_pot_mult = 0.5).
## Its strikes deal 10 x 1.6 x 0.9 = 14.4.

const MASKED_PATH: String = "res://data/foes/masked_duelist.tres"


func _masked(phrases: Array) -> FoeData:
	var foe: FoeData = _foe(phrases, 0.0, 500.0)
	foe.foe_index = 1
	foe.strike_scale = 0.9
	foe.whiff_pot_mult = 0.5
	return foe


## Two good parries: 14.4 x 1.25 = 18, then (18 + 14.4) x 1.25 = 40.5.
func _two_goods(m: DuelModel) -> void:
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.4)
	m.press_parry()
	assert_almost_eq(m.ki, 40.5, 0.000001)
	m.take_events()


func test_whiff_halves_the_pot() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5]]))
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 1.5)
	m.press_parry()
	var events: Array[DuelEvent] = m.take_events()
	var whiff: DuelEvent = _first(events, DuelEvent.Type.WHIFF)
	assert_almost_eq(m.ki, 20.25, 0.000001)
	assert_almost_eq(whiff.amount, 20.25, 0.000001)
	assert_eq(m.hero_hp, 5, "halving is not a hit")
	assert_false(_has(events, DuelEvent.Type.HIT))
	assert_false(_has(events, DuelEvent.Type.BUST))
	assert_eq(m.streak, 0)


func test_whiff_amount_is_ki_lost_not_kept() -> void:
	var foe: FoeData = _masked([[0, 0.5]])
	foe.whiff_pot_mult = 0.25
	var m: DuelModel = _model(foe)
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 1.5)
	m.press_parry()
	var whiff: DuelEvent = _first(m.take_events(), DuelEvent.Type.WHIFF)
	assert_almost_eq(m.ki, 10.125, 0.000001)
	assert_almost_eq(whiff.amount, 30.375, 0.000001)


func test_second_whiff_after_lockout_halves_again() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5]]))
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 1.5)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 1.5 + Tuning.WHIFF_LOCKOUT + 0.01)
	m.take_events()
	m.press_parry()
	var whiff: DuelEvent = _first(m.take_events(), DuelEvent.Type.WHIFF)
	assert_almost_eq(m.ki, 10.125, 0.000001)
	assert_almost_eq(whiff.amount, 10.125, 0.000001)


func test_press_just_outside_good_window_halves() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5, 2.0]]))
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 2.0 - Tuning.PARRY_GOOD_WINDOW - 0.001)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.WHIFF))
	assert_almost_eq(m.ki, 20.25, 0.000001)


func test_early_whiff_also_halves() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5, 2.0]]))
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 1.5)
	m.press_parry()
	var whiff: DuelEvent = _first(m.take_events(), DuelEvent.Type.WHIFF)
	assert_eq(whiff.cause, DuelEvent.Cause.EARLY)
	assert_almost_eq(m.ki, 20.25, 0.000001)


func test_whiff_with_empty_pot_loses_nothing() -> void:
	var m: DuelModel = _model(_masked([[0]]))
	_go_to(m, 0.5)
	m.press_parry()
	assert_eq(_first(m.take_events(), DuelEvent.Type.WHIFF).amount, 0.0)
	assert_eq(m.ki, 0.0)


func test_locked_press_does_not_halve() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5]]))
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 1.5)
	m.press_parry()
	m.take_events()
	m.press_parry()
	assert_eq(_types(m.take_events()), [DuelEvent.Type.LOCKED] as Array[DuelEvent.Type])
	assert_almost_eq(m.ki, 20.25, 0.000001)


func test_press_while_evasive_does_not_halve() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5]]))
	_two_goods(m)
	_go_to(m, FIRST_IMPACT + 1.5)
	m.press_dodge()
	m.press_parry()
	assert_false(_has(m.take_events(), DuelEvent.Type.WHIFF))
	assert_almost_eq(m.ki, 40.5, 0.000001)


func test_press_while_drawing_does_not_halve() -> void:
	var m: DuelModel = _model(_masked([[0, 0.5]]))
	_two_goods(m)
	m.press_draw()
	m.take_events()
	m.press_parry()
	assert_false(_has(m.take_events(), DuelEvent.Type.WHIFF))
	_go_to(m, m.clock + Tuning.DRAW_DAMAGE_DELAY + 0.01)
	assert_almost_eq(m.foe_hp, 500.0 - 40.5, 0.000001, "the full pot still lands")


func test_other_foes_keep_the_pot_on_a_whiff() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 1.0)
	m.take_events()
	m.press_parry()
	assert_eq(_first(m.take_events(), DuelEvent.Type.WHIFF).amount, 0.0)
	assert_almost_eq(m.ki, 16.0, 0.000001)


func test_masked_duelist_resource() -> void:
	var foe: FoeData = load(MASKED_PATH) as FoeData
	assert_not_null(foe)
	assert_eq(foe.display_name, "Masked Duelist")
	assert_eq(foe.foe_index, 1)
	assert_eq(foe.rank, FoeData.Rank.REGULAR)
	assert_eq(foe.hp, 500.0)
	assert_eq([foe.gap_min, foe.gap_max, foe.lead], [0.7, 1.1, 0.95])
	assert_eq(foe.phrases.size(), 3)
	assert_eq(foe.phrases[2], PackedFloat64Array([0, 0.26, 0.52]))
	assert_eq(foe.red_chance, 0.08)
	assert_eq(foe.strike_scale, 0.9)
	assert_eq(foe.whiff_pot_mult, 0.5)


func test_whiff_pot_mult_stays_in_range() -> void:
	var foe: FoeData = FoeData.new()
	assert_eq(foe.whiff_pot_mult, 1.0, "no twist by default")
	for path: String in ["res://data/foes/ronin.tres", MASKED_PATH]:
		var data: FoeData = load(path) as FoeData
		assert_between(data.whiff_pot_mult, 0.0, 1.0, path)


func test_act1_pool_has_ronin_and_masked() -> void:
	var act: ActMapData = load("res://data/acts/act1.tres") as ActMapData
	var names: Array[String] = []
	for foe: FoeData in act.duel_foes:
		names.append(foe.display_name)
	assert_eq(names.slice(0, 2), ["Ronin", "Masked Duelist"] as Array[String])
