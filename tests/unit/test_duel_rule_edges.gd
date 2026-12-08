extends DuelTestCase
## Edge cases the specialist QA review found untested (docs/PROJECT_CONTEXT.md, "The duel"):
## window edges, ties, the post-draw phrase delay, seeded determinism, overkill against max HP,
## slow-motion counting, dodge keeping the pot, and the whiff lockout boundary.

const TINY: float = 1e-9
const OUTSIDE: float = 1e-6


func _first_impact() -> float:
	# Same float operations as DuelModel._start_phrase, so tests can hit impact times exactly.
	return Tuning.DUEL_FIRST_PHRASE_DELAY + LEAD + 0.0


## Parry result for a single strike when the press is `offset` seconds from impact.
func _parry_at(offset: float) -> DuelEvent.Type:
	var m: DuelModel = _model(_foe([[0]]))
	m.advance(_first_impact() + offset)
	m.take_events()
	m.press_parry()
	var events: Array[DuelEvent] = m.take_events()
	return events[0].type if not events.is_empty() else DuelEvent.Type.HIT


func _count(events: Array[DuelEvent], type: DuelEvent.Type) -> int:
	return _types(events).count(type)


# --- Parry windows ---


func test_perfect_window_edges_are_inside() -> void:
	var w: float = Tuning.PARRY_PERFECT_WINDOW - TINY
	assert_eq(_parry_at(-w), DuelEvent.Type.PARRY_PERFECT)
	assert_eq(_parry_at(w), DuelEvent.Type.PARRY_PERFECT)


func test_just_past_perfect_is_good() -> void:
	var w: float = Tuning.PARRY_PERFECT_WINDOW + OUTSIDE
	assert_eq(_parry_at(-w), DuelEvent.Type.PARRY_GOOD)
	assert_eq(_parry_at(w), DuelEvent.Type.PARRY_GOOD)


func test_good_window_edges_are_inside() -> void:
	var w: float = Tuning.PARRY_GOOD_WINDOW - TINY
	assert_eq(_parry_at(-w), DuelEvent.Type.PARRY_GOOD)
	assert_eq(_parry_at(w), DuelEvent.Type.PARRY_GOOD)


func test_just_outside_good_window_whiffs() -> void:
	var w: float = Tuning.PARRY_GOOD_WINDOW + OUTSIDE
	assert_eq(_parry_at(-w), DuelEvent.Type.WHIFF, "too early")
	assert_eq(_parry_at(w), DuelEvent.Type.WHIFF, "too late: the strike already hit")


func test_parry_tie_picks_the_earlier_strike() -> void:
	var m: DuelModel = _model(_foe([[0, 0.25]]))
	var i0: float = Tuning.DUEL_FIRST_PHRASE_DELAY + LEAD + 0.0
	var i1: float = Tuning.DUEL_FIRST_PHRASE_DELAY + LEAD + 0.25
	var mid: float = (i0 + i1) / 2.0
	assert_eq(absf(i0 - mid), absf(i1 - mid), "precondition: an exact tie")
	m.advance(mid)
	m.take_events()
	m.press_parry()
	var parried: DuelEvent = m.take_events()[0]
	assert_eq(parried.strike_id, m.strikes[0].id, "earlier strike wins the tie")
	assert_false(m.strikes[1].resolved)


# --- Draw ---


func test_draw_delays_the_next_phrase() -> void:
	var foe: FoeData = _foe([[0]])
	foe.gap_min = 0.1
	foe.gap_max = 0.1
	var m: DuelModel = _model(foe)
	m.advance(_first_impact())
	m.press_parry()
	_go_to(m, _first_impact() + 0.01)
	m.press_draw()
	m.take_events()
	var next_at: float = m.clock + Tuning.DRAW_CINEMATIC_DURATION + Tuning.DRAW_NEXT_PHRASE_DELAY
	_go_to(m, next_at - 0.01)
	assert_false(_has(m.take_events(), DuelEvent.Type.PHRASE_START), "the 0.1 s gap is overridden")
	_go_to(m, next_at + 0.01)
	assert_true(_has(m.take_events(), DuelEvent.Type.PHRASE_START))


# --- Determinism ---


func _strike_log(seed_value: int, red: float) -> Array:
	var foe: FoeData = _foe([[0], [0, 0.3], [0, 0.25, 0.5]], red)
	foe.gap_min = 0.5
	foe.gap_max = 2.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var m: DuelModel = DuelModel.new(foe, rng, 99, 99)
	var seen: Dictionary = {}
	var log: Array = []
	for i: int in 900:
		m.advance(1.0 / 60.0)
		for s: DuelStrike in m.strikes:
			if not seen.has(s.id):
				seen[s.id] = true
				log.append([s.id, s.impact_time, s.red])
	return log


func test_same_seed_gives_the_same_duel() -> void:
	var a: Array = _strike_log(42, 0.3)
	assert_gt(a.size(), 5, "enough strikes to compare")
	assert_eq(a, _strike_log(42, 0.3))


func test_red_roll_is_drawn_even_at_zero_chance() -> void:
	var zero: Array = _strike_log(42, 0.0)
	var half: Array = _strike_log(42, 0.5)
	assert_eq(zero.size(), half.size())
	for i: int in zero.size():
		assert_eq(zero[i][1], half[i][1], "impact times match, so the roll order is the same")


# --- Overkill gold ---


func _draw_and_finish(m: DuelModel) -> Array[DuelEvent]:
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	return m.take_events()


func test_overkill_divides_by_max_hp_not_remaining() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, 20.0))
	m.advance(_first_impact())
	m.press_parry()
	_draw_and_finish(m)
	assert_almost_eq(m.foe_hp, 4.0, 0.000001)
	# Next phrase starts at first impact + gap (5 s); its strike lands one lead later.
	var second: float = _first_impact() + 5.0 + LEAD
	_go_to(m, second)
	m.press_parry()
	var won: DuelEvent = _first(_draw_and_finish(m), DuelEvent.Type.FOE_DEFEATED)
	# excess 16 - 4 = 12; floor(10 * (1 + 12 / 20)) = 16. Remaining HP would give the cap, 30.
	assert_eq(won.gold, 16)


func test_elite_and_boss_base_gold() -> void:
	for rank: FoeData.Rank in [FoeData.Rank.ELITE, FoeData.Rank.BOSS]:
		var foe: FoeData = _foe([[0]], 0.0, 16.0)
		foe.rank = rank
		var m: DuelModel = _model(foe)
		m.advance(_first_impact())
		m.press_parry()
		var won: DuelEvent = _first(_draw_and_finish(m), DuelEvent.Type.FOE_DEFEATED)
		var base: int = (
			Tuning.GOLD_BASE_ELITE if rank == FoeData.Rank.ELITE else Tuning.GOLD_BASE_BOSS
		)
		assert_eq(won.gold, base, "no excess: base gold only")


# --- Streak, slow motion, dodge ---


func _parry_run(perfect_flags: Array[bool]) -> Array[DuelEvent]:
	var offsets: Array = []
	for i: int in perfect_flags.size():
		offsets.append(0.5 * i)
	var m: DuelModel = _model(_foe([offsets]))
	var all: Array[DuelEvent] = []
	for i: int in perfect_flags.size():
		var impact: float = _first_impact() + 0.5 * i
		_go_to(m, impact if perfect_flags[i] else impact + 0.1)
		m.press_parry()
		all.append_array(m.take_events())
	return all


func test_slow_motion_counts_perfects_not_parries() -> void:
	var events: Array[DuelEvent] = _parry_run([true, true, true, true, false, true])
	assert_eq(_count(events, DuelEvent.Type.PARRY_GOOD), 1)
	var types: Array[DuelEvent.Type] = _types(events)
	assert_eq(_count(events, DuelEvent.Type.SLOWMO), 1)
	assert_eq(types.back(), DuelEvent.Type.SLOWMO, "fires on the 5th perfect, the 6th parry")


func test_slow_motion_on_every_fifth_perfect() -> void:
	var flags: Array[bool] = []
	for i: int in 10:
		flags.append(true)
	assert_eq(_count(_parry_run(flags), DuelEvent.Type.SLOWMO), 2)


func test_dodge_keeps_pot_and_streak() -> void:
	var m: DuelModel = _model(_foe([[0, 1.0]]))
	m.advance(_first_impact())
	m.press_parry()
	var ki: float = m.ki
	_go_to(m, _first_impact() + 0.9)
	m.press_dodge()
	_go_to(m, _first_impact() + 1.1)
	assert_true(_has(m.take_events(), DuelEvent.Type.DODGED))
	assert_eq(m.ki, ki, "dodging banks nothing and keeps the pot")
	assert_eq(m.streak, 1)


func test_whiff_lockout_ends_exactly_at_lockout() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	m.advance(1.0)
	m.press_parry()
	m.advance(Tuning.WHIFF_LOCKOUT - 0.001)
	assert_true(m.is_locked())
	var n: DuelModel = _model(_foe([[0]]))
	n.advance(1.0)
	n.press_parry()
	n.advance(Tuning.WHIFF_LOCKOUT)
	assert_false(n.is_locked())
