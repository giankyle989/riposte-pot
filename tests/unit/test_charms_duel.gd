extends DuelTestCase
## Duel charms (P2.15): Red Dodge Ki x1.2, every 5th parry in a row automatic, a draw within 10%
## above the kill line heals 1 HP, Ride the Line (extra Ki x1.1 on a parry at the kill line).
## Rulings (owner, 2026-12-08): the auto parry fires at the end of the strike's window, counts as
## a good parry, never takes a red strike and never triggers slow motion.

const BIG_HP: float = 1000000.0
const FIVE: Array = [[0, 0.5, 1.0, 1.5, 2.0]]
const RED_DODGE: CharmData = preload("res://data/charms/red_dodge.tres")
const FIFTH_PARRY: CharmData = preload("res://data/charms/fifth_parry.tres")
const LINE_HEAL: CharmData = preload("res://data/charms/line_heal.tres")
const RIDE_THE_LINE: CharmData = preload("res://data/charms/ride_the_line.tres")
const WIDE_GUARD: CharmData = preload("res://data/charms/wide_guard.tres")


func _with(charms: Array[CharmData]) -> DuelModifiers:
	return DuelModifiers.for_build(null, charms)


## Parries the first n strikes of FIVE perfectly (at impact).
func _parry_perfect(m: DuelModel, n: int) -> void:
	for i: int in n:
		_go_to(m, FIRST_IMPACT + 0.5 * i)
		m.press_parry()


func _draw_and_land(m: DuelModel) -> Array[DuelEvent]:
	m.take_events()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	return m.take_events()


# --- Data ---


func test_charm_data_values() -> void:
	assert_almost_eq(RED_DODGE.red_dodge_mult, 1.2, 0.000001)
	assert_eq(FIFTH_PARRY.auto_parry_every, 5)
	assert_almost_eq(LINE_HEAL.kill_heal_band, 0.1, 0.000001)
	assert_eq(LINE_HEAL.kill_heal_hp, 1)
	assert_almost_eq(RIDE_THE_LINE.ride_line_mult, 1.1, 0.000001)
	for charm: CharmData in [RED_DODGE, FIFTH_PARRY, LINE_HEAL, RIDE_THE_LINE]:
		assert_ne(charm.id, &"")
		assert_ne(charm.display_name, "")
		assert_between(charm.price, 40, 60)


func test_plain_build_has_no_duel_charms() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	assert_eq(mods.red_dodge_mult, 1.0)
	assert_false(mods.auto_parries(4))
	assert_eq(mods.kill_heal(60.0, 60.0), 0)
	assert_eq(mods.ride_line_mult, 1.0)


# --- Red Dodge ---


func test_dodging_a_red_multiplies_ki() -> void:
	var m: DuelModel = _model(_foe([[0]], 1.0), 5, _with([RED_DODGE]))
	m.ki = 100.0
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 0.01)
	assert_true(_has(m.take_events(), DuelEvent.Type.DODGED))
	assert_almost_eq(m.ki, 120.0, 0.000001)


func test_two_reds_in_one_dodge_multiply_twice() -> void:
	var m: DuelModel = _model(_foe([[0, 0.1]], 1.0), 5, _with([RED_DODGE]))
	m.ki = 100.0
	_go_to(m, FIRST_IMPACT - 0.05)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 0.11)
	assert_almost_eq(m.ki, 144.0, 0.000001)


func test_dodging_a_normal_strike_changes_nothing() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _with([RED_DODGE]))
	m.ki = 100.0
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 0.01)
	assert_eq(m.ki, 100.0)


func test_dodging_a_red_keeps_the_streak() -> void:
	var m: DuelModel = _model(_foe([[0]], 1.0), 5, _with([RED_DODGE]))
	m.streak = 3
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 0.01)
	assert_eq(m.streak, 3)


# --- Every 5th parry ---


func test_fifth_strike_parries_itself_as_good() -> void:
	var m: DuelModel = _model(_foe(FIVE, 0.0, BIG_HP), 5, _with([FIFTH_PARRY]))
	_parry_perfect(m, 4)
	var before: float = m.ki
	m.take_events()
	_go_to(m, FIRST_IMPACT + 2.0 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	var events: Array[DuelEvent] = m.take_events()
	assert_true(_has(events, DuelEvent.Type.PARRY_GOOD))
	assert_false(_has(events, DuelEvent.Type.HIT))
	assert_false(_has(events, DuelEvent.Type.SLOWMO))
	assert_almost_eq(m.ki, (before + 10.0) * Tuning.PARRY_GOOD_MULT, 0.000001)
	assert_eq(m.streak, 5)
	assert_eq(m.hero_hp, 5)


func test_auto_parry_is_marked() -> void:
	var m: DuelModel = _model(_foe(FIVE, 0.0, BIG_HP), 5, _with([FIFTH_PARRY]))
	_parry_perfect(m, 4)
	m.take_events()
	_go_to(m, FIRST_IMPACT + 2.0 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(_first(m.take_events(), DuelEvent.Type.PARRY_GOOD).cause, DuelEvent.Cause.AUTO)


func test_a_press_in_the_window_still_wins_and_can_be_perfect() -> void:
	var m: DuelModel = _model(_foe(FIVE, 0.0, BIG_HP), 5, _with([FIFTH_PARRY]))
	_parry_perfect(m, 5)
	assert_eq(m.streak, 5)
	assert_almost_eq(m.ki, 252.9536, 0.0001)


func test_fourth_strike_is_not_automatic() -> void:
	var m: DuelModel = _model(_foe(FIVE, 0.0, BIG_HP), 5, _with([FIFTH_PARRY]))
	_parry_perfect(m, 3)
	_go_to(m, FIRST_IMPACT + 1.5 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(m.hero_hp, 3)
	assert_eq(m.ki, 0.0)


func test_without_the_charm_the_fifth_busts() -> void:
	var m: DuelModel = _model(_foe(FIVE, 0.0, BIG_HP), 5)
	_parry_perfect(m, 4)
	_go_to(m, FIRST_IMPACT + 2.0 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(m.streak, 0)
	assert_eq(m.ki, 0.0)


func test_a_red_fifth_strike_is_never_automatic() -> void:
	var m: DuelModel = _model(_foe([[0]], 1.0), 5, _with([FIFTH_PARRY]))
	m.streak = 4
	m.ki = 50.0
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_true(_has(m.take_events(), DuelEvent.Type.BUST))
	assert_eq(m.streak, 0)


func test_every_fifth_repeats_at_ten() -> void:
	var mods: DuelModifiers = _with([FIFTH_PARRY])
	assert_true(mods.auto_parries(4))
	assert_true(mods.auto_parries(9))
	assert_false(mods.auto_parries(5))
	assert_false(mods.auto_parries(0))


func test_auto_parry_never_fires_during_a_draw() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([FIFTH_PARRY]))
	m.streak = 4
	m.ki = 50.0
	_go_to(m, FIRST_IMPACT - 0.05)
	m.press_draw()
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	var events: Array[DuelEvent] = m.take_events()
	assert_false(_has(events, DuelEvent.Type.PARRY_GOOD))
	assert_true(_has(events, DuelEvent.Type.BUST))
	assert_true(_has(events, DuelEvent.Type.DRAW_CANCELLED))
	assert_eq(m.hero_hp, 3)


func test_auto_parry_waits_for_a_widened_window() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with([FIFTH_PARRY, WIDE_GUARD]))
	m.streak = 4
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(m.streak, 4)
	m.take_events()
	_go_to(m, FIRST_IMPACT + 0.17 + 0.01)
	assert_eq(_first(m.take_events(), DuelEvent.Type.PARRY_GOOD).cause, DuelEvent.Cause.AUTO)
	assert_eq(m.streak, 5)


func test_a_dodged_strike_keeps_the_count_for_the_next() -> void:
	var m: DuelModel = _model(_foe([[0, 1.0]], 0.0, BIG_HP), 5, _with([FIFTH_PARRY]))
	m.streak = 4
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 1.0 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(m.streak, 5)
	assert_eq(m.hero_hp, 5)
