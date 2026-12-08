extends DuelTestCase
## Bust charms (P2.16): a bust keeps 20% of the pot; the first bust each duel costs 1 HP; Blood
## Price (draws x1.5, every bust +1 HP after the other rules); Last Stand (at exactly 1 HP the
## parry multipliers get a x1.5 growth transform, stacking with Cursed).

const BIG_HP: float = 1000000.0
const KEEP_FIFTH: CharmData = preload("res://data/charms/bust_keep.tres")
const FIRST_BUST: CharmData = preload("res://data/charms/first_bust.tres")
const BLOOD_PRICE: CharmData = preload("res://data/charms/blood_price.tres")
const LAST_STAND: CharmData = preload("res://data/charms/last_stand.tres")


func _with(charms: Array[CharmData], blade: BladeData = null) -> DuelModifiers:
	return DuelModifiers.for_build(blade, charms)


func _oni() -> FoeData:
	var foe: FoeData = _foe([[0, 1.0]], 0.0, BIG_HP)
	foe.bust_hp_loss = 3
	return foe


## Lets the strike at impact time `at` go by and returns its events.
func _miss(m: DuelModel, at: float) -> Array[DuelEvent]:
	m.take_events()
	_go_to(m, at + Tuning.PARRY_GOOD_WINDOW + 0.01)
	return m.take_events()


func test_charm_data_values() -> void:
	assert_almost_eq(KEEP_FIFTH.bust_keep, 0.2, 0.000001)
	assert_eq(FIRST_BUST.first_bust_hp, 1)
	assert_eq(BLOOD_PRICE.draw_mult, 1.5)
	assert_eq(BLOOD_PRICE.bust_hp_add, 1)
	assert_eq(LAST_STAND.last_stand_growth, 1.5)
	for charm: CharmData in [KEEP_FIFTH, FIRST_BUST, BLOOD_PRICE, LAST_STAND]:
		assert_ne(charm.id, &"")
		assert_ne(charm.display_name, "")
		assert_between(charm.price, 40, 60)


func test_plain_build_has_no_bust_charms() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	assert_eq(mods.bust_keep, 0.0)
	assert_eq(mods.first_bust_hp, 0)
	assert_eq(mods.bust_hp_add, 0)
	assert_eq(mods.parry_mult(true, 1), Tuning.PARRY_PERFECT_MULT)


# --- Bust keeps 20% ---


func test_a_bust_keeps_a_fifth_of_the_pot() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([KEEP_FIFTH]))
	m.ki = 100.0
	var bust: DuelEvent = _first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST)
	assert_almost_eq(bust.amount, 80.0, 0.000001)
	assert_almost_eq(m.ki, 20.0, 0.000001)
	assert_eq(m.hero_hp, 3)


func test_a_broken_draw_keeps_a_fifth_of_the_draw_pot() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([KEEP_FIFTH]))
	m.ki = 100.0
	_go_to(m, FIRST_IMPACT - 0.05)
	m.press_draw()
	var events: Array[DuelEvent] = _miss(m, FIRST_IMPACT)
	assert_true(_has(events, DuelEvent.Type.DRAW_CANCELLED))
	assert_almost_eq(m.ki, 20.0, 0.000001)
	assert_eq(m.state, DuelModel.State.FIGHTING)


func test_a_plain_hit_keeps_nothing() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([KEEP_FIFTH]))
	assert_true(_has(_miss(m, FIRST_IMPACT), DuelEvent.Type.HIT))
	assert_eq(m.ki, 0.0)


# --- First bust costs 1 HP ---


func test_first_bust_costs_one_then_the_foe_amount() -> void:
	var m: DuelModel = _model(_oni(), 5, _with([FIRST_BUST]))
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).hp_lost, 1)
	assert_eq(m.hero_hp, 4)
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT + 1.0), DuelEvent.Type.BUST).hp_lost, 3)
	assert_eq(m.hero_hp, 1)


func test_a_plain_hit_does_not_use_up_the_first_bust() -> void:
	var m: DuelModel = _model(_oni(), 5, _with([FIRST_BUST]))
	assert_true(_has(_miss(m, FIRST_IMPACT), DuelEvent.Type.HIT))
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT + 1.0), DuelEvent.Type.BUST).hp_lost, 1)


# --- Blood Price ---


func test_blood_price_draws_deal_more() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([BLOOD_PRICE]))
	m.ki = 1000.0
	assert_eq(m.draw_damage(), 1500.0)


func test_blood_price_adds_one_to_every_bust() -> void:
	var m: DuelModel = _model(_oni(), 5, _with([BLOOD_PRICE]))
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).hp_lost, 4)
	assert_eq(m.hero_hp, 1)


func test_blood_price_after_the_first_bust_rule() -> void:
	var m: DuelModel = _model(_oni(), 5, _with([FIRST_BUST, BLOOD_PRICE]))
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).hp_lost, 2)


func test_blood_price_leaves_plain_hits_alone() -> void:
	var m: DuelModel = _model(_oni(), 5, _with([BLOOD_PRICE]))
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.HIT).hp_lost, Tuning.HIT_HP_LOSS)


# --- Last Stand ---


func test_last_stand_only_at_one_hp() -> void:
	var mods: DuelModifiers = _with([LAST_STAND])
	assert_almost_eq(mods.parry_mult(true, 1), 1.9, 0.000001)
	assert_almost_eq(mods.parry_mult(false, 1), 1.375, 0.000001)
	assert_eq(mods.parry_mult(true, 2), Tuning.PARRY_PERFECT_MULT)


func test_last_stand_stacks_with_cursed() -> void:
	var cursed: BladeData = BladeData.new()
	cursed.ki_growth_mult = 1.5
	assert_almost_eq(_with([LAST_STAND], cursed).parry_mult(false, 1), 1.5625, 0.000001)


func test_last_stand_in_a_duel() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 1, _with([LAST_STAND]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	assert_almost_eq(m.ki, 19.0, 0.000001)


func test_last_stand_with_perfect_edge() -> void:
	var edge: CharmData = CharmData.new()
	edge.perfect_mult = 2.0
	assert_almost_eq(_with([LAST_STAND, edge]).parry_mult(true, 1), 2.5, 0.000001)


func test_a_broken_draw_is_the_first_bust() -> void:
	var m: DuelModel = _model(_oni(), 5, _with([FIRST_BUST]))
	m.ki = 50.0
	_go_to(m, FIRST_IMPACT - 0.05)
	m.press_draw()
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).hp_lost, 1)
	assert_eq(m.hero_hp, 4)
	# The draw cancelled the later strike, so the next bust is in a new phrase.
	m.ki = 50.0
	var next_impact: float = FIRST_IMPACT + 1.0 + 5.0 + LEAD
	assert_eq(_first(_miss(m, next_impact), DuelEvent.Type.BUST).hp_lost, 3)


func test_a_broken_draw_loses_only_the_unkept_pot() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([KEEP_FIFTH]))
	m.ki = 100.0
	_go_to(m, FIRST_IMPACT - 0.05)
	m.press_draw()
	assert_almost_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).amount, 80.0, 0.000001)


func test_two_busts_keep_a_fifth_of_a_fifth() -> void:
	var m: DuelModel = _model(_foe([[0, 1.0]], 0.0, BIG_HP), 5, _with([KEEP_FIFTH]))
	m.ki = 100.0
	_miss(m, FIRST_IMPACT)
	var second: DuelEvent = _first(_miss(m, FIRST_IMPACT + 1.0), DuelEvent.Type.BUST)
	assert_almost_eq(second.amount, 16.0, 0.000001)
	assert_almost_eq(m.ki, 4.0, 0.000001)


func test_blood_price_draw_lands_multiplied() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 1000.0), 5, _with([BLOOD_PRICE]))
	m.ki = 700.0
	_go_to(m, 0.5)
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	assert_eq(m.state, DuelModel.State.WON)


func test_last_stand_follows_the_hero_hp() -> void:
	var m: DuelModel = _model(_foe([[0, 1.0]], 0.0, BIG_HP), 2, _with([LAST_STAND]))
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_almost_eq(m.ki, 12.5, 0.000001)
	m.hero_hp = 1
	_go_to(m, FIRST_IMPACT + 1.0 - 0.1)
	m.press_parry()
	assert_almost_eq(m.ki, 30.9375, 0.000001)
