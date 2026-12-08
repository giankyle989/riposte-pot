extends DuelTestCase
## Kill-line charms (P2.15): a draw within 10% above the kill line heals 1 HP; Ride the Line
## (extra Ki x1.1 on a parry made at the kill line, checked before the strike lands, not Cursed).

const BIG_HP: float = 1000000.0
const FIVE: Array = [[0, 0.5, 1.0, 1.5, 2.0]]
const RED_DODGE: CharmData = preload("res://data/charms/red_dodge.tres")
const FIFTH_PARRY: CharmData = preload("res://data/charms/fifth_parry.tres")
const LINE_HEAL: CharmData = preload("res://data/charms/line_heal.tres")
const RIDE_THE_LINE: CharmData = preload("res://data/charms/ride_the_line.tres")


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


# --- Kill-line heal ---


func test_kill_heal_band_is_inclusive() -> void:
	var mods: DuelModifiers = _with([LINE_HEAL])
	assert_eq(mods.kill_heal(60.0, 60.0), 1)
	assert_eq(mods.kill_heal(66.0, 60.0), 1)
	assert_eq(mods.kill_heal(66.5, 60.0), 0)
	assert_eq(mods.kill_heal(59.9, 60.0), 0)


func test_a_draw_on_the_line_heals_one() -> void:
	# Perfect: Ki 16 on a 15 HP foe (16 <= 16.5).
	var m: DuelModel = _model(_foe([[0]], 0.0, 15.0), 3, _with([LINE_HEAL]))
	_parry_perfect(m, 1)
	var events: Array[DuelEvent] = _draw_and_land(m)
	var heal: DuelEvent = _first(events, DuelEvent.Type.HERO_HEAL)
	assert_not_null(heal)
	assert_eq(heal.amount, 1.0)
	# Charm heal, then the win heal.
	assert_eq(m.hero_hp, 5)


func test_a_draw_far_past_the_line_does_not_heal() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 10.0), 3, _with([LINE_HEAL]))
	_parry_perfect(m, 1)
	assert_false(_has(_draw_and_land(m), DuelEvent.Type.HERO_HEAL))
	assert_eq(m.hero_hp, 4)


func test_the_heal_is_capped_at_max_hp() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 15.0), 5, _with([LINE_HEAL]))
	_parry_perfect(m, 1)
	_draw_and_land(m)
	assert_eq(m.hero_hp, 5)


func test_kill_heal_uses_draw_damage() -> void:
	var blade: BladeData = BladeData.new()
	blade.draw_mult = 2.0
	var mods: DuelModifiers = DuelModifiers.for_build(blade, [LINE_HEAL] as Array[CharmData])
	# Ki 16 x2 = 32 on 30 HP heals; raw Ki 16 would not reach the line.
	var m: DuelModel = _model(_foe([[0]], 0.0, 30.0), 3, mods)
	_parry_perfect(m, 1)
	assert_true(_has(_draw_and_land(m), DuelEvent.Type.HERO_HEAL))


# --- Ride the Line ---


func test_parry_at_the_kill_line_gets_the_extra() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 60.0), 5, _with([RIDE_THE_LINE]))
	m.ki = 60.0
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_almost_eq(m.ki, 96.25, 0.000001)


func test_parry_below_the_line_gets_no_extra() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 60.0), 5, _with([RIDE_THE_LINE]))
	m.ki = 50.0
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_almost_eq(m.ki, 75.0, 0.000001)


func test_extra_is_not_cursed() -> void:
	var blade: BladeData = BladeData.new()
	blade.ki_growth_mult = 1.5
	var mods: DuelModifiers = DuelModifiers.for_build(blade, [RIDE_THE_LINE] as Array[CharmData])
	var m: DuelModel = _model(_foe([[0]], 0.0, 60.0), 5, mods)
	m.ki = 60.0
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_parry()
	assert_almost_eq(m.ki, 105.875, 0.000001)


func test_auto_parry_also_rides_the_line() -> void:
	var mods: DuelModifiers = _with([FIFTH_PARRY, RIDE_THE_LINE])
	var m: DuelModel = _model(_foe([[0]], 0.0, 60.0), 5, mods)
	m.ki = 60.0
	m.streak = 4
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_almost_eq(m.ki, 96.25, 0.000001)


func test_a_busted_draw_does_not_heal() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 60.0), 3, _with([LINE_HEAL]))
	m.ki = 60.0
	_go_to(m, FIRST_IMPACT - 0.05)
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	var events: Array[DuelEvent] = m.take_events()
	assert_true(_has(events, DuelEvent.Type.BUST))
	assert_false(_has(events, DuelEvent.Type.HERO_HEAL))
	assert_eq(m.hero_hp, 1)


func test_no_heal_event_at_full_hp() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 15.0), 5, _with([LINE_HEAL]))
	_parry_perfect(m, 1)
	assert_false(_has(_draw_and_land(m), DuelEvent.Type.HERO_HEAL))


func test_kill_heal_reads_the_twin_body_drawn_at() -> void:
	var foe: FoeData = _foe([[0]], 0.0, 20.0)
	foe.bodies = 2
	var on_line: DuelModel = _model(foe, 3, _with([LINE_HEAL]))
	on_line.bodies.hp[1] = 30.0
	on_line.ki = 10.5
	assert_true(_has(_draw_and_land(on_line), DuelEvent.Type.HERO_HEAL))
	var other: DuelModel = _model(foe, 3, _with([LINE_HEAL]))
	other.bodies.hp[1] = 30.0
	other.ki = 30.0
	assert_false(_has(_draw_and_land(other), DuelEvent.Type.HERO_HEAL))
