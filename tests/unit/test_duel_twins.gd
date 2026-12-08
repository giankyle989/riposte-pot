extends DuelTestCase
## Twin Kunoichi (P2.10): FoeData.bodies = 2 splits hp into two twins. Strikes alternate twin by
## twin across phrases (A first). The target is the twin of the strike resolved last; a draw
## hits only the target, and damage past its HP is wasted. Both twins down wins the duel.
## Test strikes deal 10; perfects give 16, 41.6, 82.56, then 148.096 Ki.

const TWINS: FoeData = preload("res://data/foes/twin_kunoichi.tres")
const ACT1: ActMapData = preload("res://data/acts/act1.tres")


func _twins(phrases: Array, hp: float = 200.0) -> FoeData:
	var foe: FoeData = _foe(phrases, 0.0, hp)
	foe.bodies = 2
	return foe


## Perfect-parries the strikes of the first phrase at the given offsets.
func _perfects(m: DuelModel, offsets: Array) -> void:
	for offset: float in offsets:
		_go_to(m, FIRST_IMPACT + offset)
		m.press_parry()


func _draw_through(m: DuelModel) -> Array[DuelEvent]:
	m.take_events()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	return m.take_events()


func test_one_body_by_default() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	assert_eq(m.bodies.hp, [60.0] as Array[float])
	assert_eq(m.bodies.target, 0)
	assert_eq(m.target_hp(), 60.0)


func test_hp_splits_between_the_twins() -> void:
	var m: DuelModel = _model(_twins([[0]]))
	assert_eq(m.bodies.hp, [100.0, 100.0] as Array[float])
	assert_eq(m.bodies.max_hp, 100.0)
	assert_eq(m.foe_hp, 200.0)
	assert_eq(m.bodies.target, 0, "twin A is the target before anything resolves")


func test_strikes_alternate_across_phrases() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5, 1.0]], 1.0e9), 1000)
	_go_to(m, Tuning.DUEL_FIRST_PHRASE_DELAY + 0.01)
	var bodies: Array[int] = []
	for s: DuelStrike in m.strikes:
		bodies.append(s.body)
	assert_eq(bodies, [0, 1, 0] as Array[int])
	_go_to(m, FIRST_IMPACT + 1.0 + 5.0 + 0.01)
	assert_eq(m.strikes[m.strikes.size() - 3].body, 1, "the next phrase carries the turn on")


func test_target_follows_the_last_resolved_strike() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5, 1.0]]))
	_perfects(m, [0.0])
	assert_eq(m.bodies.target, 0)
	_perfects(m, [0.5])
	assert_eq(m.bodies.target, 1)
	_go_to(m, FIRST_IMPACT + 1.0 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(m.bodies.target, 0, "a strike that lands also counts")


func test_same_moment_tie_goes_to_the_higher_id() -> void:
	var m: DuelModel = _model(_twins([[0, 0]]))
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.01)
	assert_eq(m.bodies.target, 1)


func test_kill_line_uses_the_targeted_twin() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5, 1.0]], 120.0))
	_perfects(m, [0.0, 0.5])
	assert_almost_eq(m.ki, 41.6, 0.000001)
	assert_false(m.kill_reached())
	_perfects(m, [1.0])
	assert_eq(m.target_hp(), 60.0)
	assert_true(m.kill_reached(), "82.56 kills one 60 HP twin, not both")


func test_draw_hits_only_the_target_and_wastes_the_excess() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5, 1.0, 1.5]]))
	_perfects(m, [0.0, 0.5, 1.0, 1.5])
	assert_eq(m.bodies.target, 1)
	var events: Array[DuelEvent] = _draw_through(m)
	var hit: DuelEvent = _first(events, DuelEvent.Type.DRAW_DAMAGE)
	assert_eq(hit.body, 1)
	assert_almost_eq(hit.amount, 148.096, 0.000001)
	assert_eq(m.bodies.hp, [100.0, 0.0] as Array[float])
	assert_eq(m.foe_hp, 100.0, "the excess does not carry to twin A")
	var down: DuelEvent = _first(events, DuelEvent.Type.BODY_DEFEATED)
	assert_eq(down.body, 1)
	assert_false(_has(events, DuelEvent.Type.FOE_DEFEATED))
	assert_eq(m.state, DuelModel.State.FIGHTING)
	assert_eq(m.bodies.target, 0, "the survivor becomes the target")


func test_draw_that_misses_the_kill_leaves_both_alive() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5]]))
	_perfects(m, [0.0, 0.5])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_almost_eq(m.bodies.hp[1], 100.0 - 41.6, 0.000001)
	assert_eq(m.bodies.hp[0], 100.0)
	assert_false(_has(events, DuelEvent.Type.BODY_DEFEATED))


func test_survivor_makes_every_strike() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5, 1.0, 1.5]]))
	_perfects(m, [0.0, 0.5, 1.0, 1.5])
	_draw_through(m)
	_go_to(m, m.clock + 10.0)
	var later: Array[DuelStrike] = m.strikes.filter(
		func(s: DuelStrike) -> bool: return s.impact_time > FIRST_IMPACT + 2.0
	)
	assert_gt(later.size(), 0)
	for s: DuelStrike in later:
		assert_eq(s.body, 0)


func test_both_twins_down_wins_with_gold_from_the_last_twin() -> void:
	var foe: FoeData = _twins([[0, 0.5, 1.0, 1.5]], 120.0)
	var m: DuelModel = _model(foe)
	_perfects(m, [0.0, 0.5, 1.0, 1.5])
	_draw_through(m)
	assert_eq(m.bodies.hp, [60.0, 0.0] as Array[float])
	# Next phrase (last impact 3.9 + gap 5): twin A makes every strike; four perfects again.
	var second: float = FIRST_IMPACT + 1.5 + 5.0 + LEAD
	for offset: float in [0.0, 0.5, 1.0, 1.5]:
		_go_to(m, second + offset)
		m.press_parry()
	assert_almost_eq(m.ki, 148.096, 0.000001)
	var events: Array[DuelEvent] = _draw_through(m)
	var won: DuelEvent = _first(events, DuelEvent.Type.FOE_DEFEATED)
	assert_not_null(won)
	var excess: float = (148.096 - 60.0) / 60.0
	var expected: int = int(
		floorf(Tuning.GOLD_BASE_DUEL * (1.0 + minf(Tuning.OVERKILL_MAX_BONUS, excess)) + 1e-9)
	)
	assert_eq(won.gold, expected, "excess is over the last twin's max HP")
	assert_eq(m.state, DuelModel.State.WON)


func test_one_body_draw_reports_body_zero() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_perfects(m, [0.0])
	assert_eq(_first(_draw_through(m), DuelEvent.Type.DRAW_DAMAGE).body, 0)


func test_twin_kunoichi_resource() -> void:
	assert_eq(TWINS.display_name, "Twin Kunoichi")
	assert_eq(TWINS.foe_index, 4)
	assert_eq(TWINS.rank, FoeData.Rank.ELITE)
	assert_eq(TWINS.hp, 40000.0)
	assert_eq(TWINS.bodies, 2)
	assert_eq([TWINS.gap_min, TWINS.gap_max, TWINS.lead], [0.55, 0.9, 0.8])
	assert_eq(TWINS.phrases.size(), 3)
	assert_eq(TWINS.phrases[0], PackedFloat64Array([0, 0.2]))
	assert_eq(TWINS.phrases[1], PackedFloat64Array([0, 0.2, 0.4]))
	assert_eq(TWINS.phrases[2], PackedFloat64Array([0, 0.16, 0.32, 0.62]))
	assert_eq(TWINS.red_chance, 0.15)
	assert_eq(TWINS.strike_scale, 1.0)


func test_twins_are_the_act1_elite() -> void:
	assert_eq(ACT1.elite_foes, [TWINS] as Array[FoeData])


func test_draw_target_is_set_at_the_press() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5]]))
	_perfects(m, [0.0])
	_go_to(m, FIRST_IMPACT + 0.1)
	var hit: DuelEvent = _first(_draw_through(m), DuelEvent.Type.DRAW_DAMAGE)
	assert_eq(hit.body, 0)
	assert_eq(m.bodies.target, 0)


func test_a_dodge_retargets() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5]]))
	_perfects(m, [0.0])
	_go_to(m, FIRST_IMPACT + 0.45)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 0.6)
	assert_true(m.strikes[1].resolved)
	assert_eq(m.bodies.target, 1)


func test_a_whiff_keeps_the_target() -> void:
	var m: DuelModel = _model(_twins([[0, 2.0]]))
	_perfects(m, [0.0])
	_go_to(m, FIRST_IMPACT + 1.0)
	m.press_parry()
	assert_true(_has(m.take_events(), DuelEvent.Type.WHIFF))
	assert_eq(m.bodies.target, 0)


func test_twin_b_strikes_alone_once_a_falls() -> void:
	var m: DuelModel = _model(_twins([[0, 0.5, 1.0, 1.5, 2.0]]))
	_perfects(m, [0.0, 0.5, 1.0, 1.5, 2.0])
	assert_eq(m.bodies.target, 0)
	var events: Array[DuelEvent] = _draw_through(m)
	assert_eq(_first(events, DuelEvent.Type.BODY_DEFEATED).body, 0)
	assert_eq(m.bodies.target, 1)
	_go_to(m, m.clock + 10.0)
	var later: Array[DuelStrike] = m.strikes.filter(
		func(s: DuelStrike) -> bool: return s.impact_time > FIRST_IMPACT + 3.0
	)
	assert_gt(later.size(), 0)
	for s: DuelStrike in later:
		assert_eq(s.body, 1)


func test_the_last_twin_falling_is_only_foe_defeated() -> void:
	var m: DuelModel = _model(_twins([[0]], 20.0))
	_perfects(m, [0.0])
	m.bodies.hit(1, 10.0)
	var events: Array[DuelEvent] = _draw_through(m)
	assert_true(_has(events, DuelEvent.Type.FOE_DEFEATED))
	assert_false(_has(events, DuelEvent.Type.BODY_DEFEATED))
