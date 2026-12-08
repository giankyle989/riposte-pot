extends DuelTestCase
## Omen edges (P2.17). Ruling: "the first draw" is the first draw pressed, so a draw broken by a
## hit still spends Five-Fold's x5 and the coin. Five-Fold's first hit and Paper Ward's first
## bust are counted apart.

const BIG_HP: float = 1000000.0
const COIN: OmenData = preload("res://data/omens/coin.tres")
const DOUBLE_STAKES: OmenData = preload("res://data/omens/double_stakes.tres")
const FIVE_FOLD: OmenData = preload("res://data/omens/five_fold.tres")
const PAPER_WARD: CharmData = preload("res://data/charms/first_bust.tres")
const BLOOD_PRICE: CharmData = preload("res://data/charms/blood_price.tres")


func _with(omen: OmenData, charms: Array[CharmData] = []) -> DuelModifiers:
	return DuelModifiers.for_build(null, charms, omen)


func _draw_now(m: DuelModel) -> Array[DuelEvent]:
	m.take_events()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	return m.take_events()


## Presses draw just before the first strike, which then breaks it.
func _broken_draw(m: DuelModel) -> Array[DuelEvent]:
	_go_to(m, FIRST_IMPACT - 0.05)
	m.take_events()
	m.press_draw()
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	return m.take_events()


func test_a_broken_first_draw_spends_the_x5() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(FIVE_FOLD))
	m.ki = 300.0
	_broken_draw(m)
	m.ki = 300.0
	assert_eq(_first(_draw_now(m), DuelEvent.Type.DRAW_DAMAGE).amount, 300.0)


func test_a_broken_first_draw_spends_the_coin() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(COIN))
	m.ki = 300.0
	var first: Array[DuelEvent] = _broken_draw(m)
	m.ki = 300.0
	var second: Array[DuelEvent] = _draw_now(m)
	assert_true(_has(first, DuelEvent.Type.OMEN_COIN))
	assert_false(_has(second, DuelEvent.Type.OMEN_COIN))
	assert_eq(_first(second, DuelEvent.Type.DRAW_DAMAGE).amount, 300.0)


func test_five_fold_hit_during_a_draw_costs_three() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(FIVE_FOLD))
	m.ki = 50.0
	var events: Array[DuelEvent] = _broken_draw(m)
	assert_eq(_first(events, DuelEvent.Type.BUST).hp_lost, 3)
	assert_true(_has(events, DuelEvent.Type.DRAW_CANCELLED))
	assert_eq(m.state, DuelModel.State.FIGHTING)
	assert_eq(m.hero_hp, 2)


func test_five_fold_plain_hit_leaves_paper_ward_for_the_first_bust() -> void:
	var mods: DuelModifiers = _with(FIVE_FOLD, [PAPER_WARD, BLOOD_PRICE])
	var m: DuelModel = _model(_foe([[0, 1.0]], 0.0, BIG_HP), 5, mods)
	m.take_events()
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(_first(m.take_events(), DuelEvent.Type.HIT).hp_lost, 3)
	m.ki = 50.0
	_go_to(m, FIRST_IMPACT + 1.0 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	# Paper Ward 1 + Blood Price 1.
	assert_eq(_first(m.take_events(), DuelEvent.Type.BUST).hp_lost, 2)


func test_a_draw_with_no_ki_keeps_the_coin_unrolled() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(COIN))
	m.press_draw()
	assert_false(_has(m.take_events(), DuelEvent.Type.OMEN_COIN))
	assert_eq(m.state, DuelModel.State.FIGHTING)
	var fresh: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(COIN))
	m.ki = 400.0
	fresh.ki = 400.0
	var coin: DuelEvent = _first(_draw_now(m), DuelEvent.Type.OMEN_COIN)
	assert_eq(coin.amount, _first(_draw_now(fresh), DuelEvent.Type.OMEN_COIN).amount)


func test_double_stakes_moves_the_boss_thresholds() -> void:
	var foe: FoeData = _foe([[0]], 0.0, 600.0)
	foe.phase_count = 3
	foe.phase_heal = 0.3
	var m: DuelModel = _model(foe, 5, _with(DOUBLE_STAKES))
	assert_eq(m.phase_threshold(1), 800.0)
	m.ki = 450.0
	var heal: DuelEvent = _first(_draw_now(m), DuelEvent.Type.HEAL)
	assert_eq(m.phase, 1)
	assert_almost_eq(heal.amount, 360.0, 0.000001)
