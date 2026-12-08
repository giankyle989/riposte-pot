extends DuelTestCase
## Akaoni Warlord (P2.11): FoeData.phase_count = 3 sets thresholds at 2/3 and 1/3 of max HP.
## A draw that leaves HP at or below a threshold changes phase; at the draw's end the boss heals
## phase_heal x max HP per threshold crossed (capped at max), only if it survives. Thresholds
## never re-arm. Test boss: 300 HP, thresholds 200 and 100, heal 90.
## Perfects on 10-damage strikes give 16, 41.6, 82.56, 148.096, then 252.9536 Ki.

const AKAONI: FoeData = preload("res://data/foes/akaoni_warlord.tres")
const ACT1: ActMapData = preload("res://data/acts/act1.tres")


func _boss(phrases: Array, hp: float = 300.0) -> FoeData:
	var foe: FoeData = _foe(phrases, 0.0, hp)
	foe.phase_count = 3
	foe.phase_heal = 0.3
	return foe


func _perfects(m: DuelModel, start: float, offsets: Array) -> void:
	for offset: float in offsets:
		_go_to(m, start + offset)
		m.press_parry()


func _draw_through(m: DuelModel) -> Array[DuelEvent]:
	m.take_events()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	return m.take_events()


func _all(events: Array[DuelEvent], type: DuelEvent.Type) -> Array[DuelEvent]:
	return events.filter(func(e: DuelEvent) -> bool: return e.type == type)


func test_no_phases_by_default() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5, 1.0]], 0.0, 30.0))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_false(_has(events, DuelEvent.Type.PHASE_CHANGE))
	assert_false(_has(events, DuelEvent.Type.HEAL))


func test_a_draw_above_the_threshold_keeps_the_phase() -> void:
	var m: DuelModel = _model(_boss([[0, 0.5, 1.0]]))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_almost_eq(m.foe_hp, 300.0 - 82.56, 0.000001)
	assert_eq(m.phase, 0)
	assert_false(_has(events, DuelEvent.Type.HEAL))


func test_crossing_a_threshold_heals_after_the_draw() -> void:
	var m: DuelModel = _model(_boss([[0, 0.5, 1.0, 1.5]]))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0, 1.5])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_eq(
		_types(events),
		(
			[
				DuelEvent.Type.DRAW_START,
				DuelEvent.Type.DRAW_DAMAGE,
				DuelEvent.Type.DRAW_END,
				DuelEvent.Type.PHASE_CHANGE,
				DuelEvent.Type.HEAL,
			]
			as Array[DuelEvent.Type]
		)
	)
	assert_eq(_first(events, DuelEvent.Type.PHASE_CHANGE).phase, 1)
	assert_almost_eq(_first(events, DuelEvent.Type.HEAL).amount, 90.0, 0.000001)
	assert_almost_eq(m.foe_hp, 300.0 - 148.096 + 90.0, 0.000001)
	assert_eq(m.phase, 1)
	assert_eq(m.state, DuelModel.State.FIGHTING)


func test_heal_waits_for_the_end_of_the_draw() -> void:
	var m: DuelModel = _model(_boss([[0, 0.5, 1.0, 1.5]]))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0, 1.5])
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_DAMAGE_DELAY + 0.01)
	assert_almost_eq(m.foe_hp, 300.0 - 148.096, 0.000001, "the damage reads first")
	assert_false(_has(m.take_events(), DuelEvent.Type.HEAL))


func test_landing_exactly_on_a_threshold_counts() -> void:
	var m: DuelModel = _model(_boss([[0]], 48.0))
	_perfects(m, FIRST_IMPACT, [0.0])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_eq(_all(events, DuelEvent.Type.PHASE_CHANGE).size(), 1)
	assert_almost_eq(m.foe_hp, 32.0 + 14.4, 0.000001)


func test_crossing_both_thresholds_heals_twice() -> void:
	var m: DuelModel = _model(_boss([[0, 0.5, 1.0, 1.5, 2.0]]))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0, 1.5, 2.0])
	var events: Array[DuelEvent] = _draw_through(m)
	var phases: Array[DuelEvent] = _all(events, DuelEvent.Type.PHASE_CHANGE)
	assert_eq([phases[0].phase, phases[1].phase], [1, 2])
	assert_eq(_all(events, DuelEvent.Type.HEAL).size(), 2)
	assert_almost_eq(m.foe_hp, 300.0 - 252.9536 + 180.0, 0.000001)
	assert_eq(m.phase, 2)


func test_thresholds_never_re_arm() -> void:
	var m: DuelModel = _model(_boss([[0, 0.5, 1.0, 1.5]]))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0, 1.5])
	_draw_through(m)
	assert_almost_eq(m.foe_hp, 241.904, 0.000001, "healed back above 200")
	# The next phrase (last impact 3.9 + gap 5): four perfects take HP to 93.808.
	_perfects(m, FIRST_IMPACT + 1.5 + 5.0 + LEAD, [0.0, 0.5, 1.0, 1.5])
	var events: Array[DuelEvent] = _draw_through(m)
	var phases: Array[DuelEvent] = _all(events, DuelEvent.Type.PHASE_CHANGE)
	assert_eq(phases.size(), 1, "only the 1/3 threshold fires")
	assert_eq(phases[0].phase, 2)


func test_no_phase_past_the_last() -> void:
	var m: DuelModel = _model(_boss([[0, 0.5, 1.0, 1.5, 2.0]]))
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0, 1.5, 2.0])
	_draw_through(m)
	assert_eq(m.phase, 2)
	_perfects(m, FIRST_IMPACT + 2.0 + 5.0 + LEAD, [0.0, 0.5, 1.0, 1.5])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_false(_has(events, DuelEvent.Type.PHASE_CHANGE))
	assert_false(_has(events, DuelEvent.Type.HEAL))
	assert_eq(m.phase, 2)
	assert_almost_eq(m.foe_hp, 227.0464 - 148.096, 0.000001)


func test_a_killing_draw_does_not_heal() -> void:
	var foe: FoeData = _boss([[0, 0.5, 1.0]], 60.0)
	foe.rank = FoeData.Rank.BOSS
	var m: DuelModel = _model(foe)
	_perfects(m, FIRST_IMPACT, [0.0, 0.5, 1.0])
	var events: Array[DuelEvent] = _draw_through(m)
	assert_false(_has(events, DuelEvent.Type.HEAL))
	assert_false(_has(events, DuelEvent.Type.PHASE_CHANGE))
	var won: DuelEvent = _first(events, DuelEvent.Type.FOE_DEFEATED)
	var bonus: float = minf(Tuning.OVERKILL_MAX_BONUS, (82.56 - 60.0) / 60.0)
	assert_eq(won.gold, int(floorf(Tuning.GOLD_BASE_BOSS * (1.0 + bonus) + 1e-9)))


func test_a_busted_draw_changes_no_phase() -> void:
	# 20 HP: the 16 Ki draw would cross both thresholds (13.3 and 6.7) had it landed.
	var m: DuelModel = _model(_boss([[0, 0.5]], 20.0))
	_perfects(m, FIRST_IMPACT, [0.0])
	_go_to(m, FIRST_IMPACT + 0.4)
	m.press_draw()
	_go_to(m, FIRST_IMPACT + 1.5)
	var events: Array[DuelEvent] = m.take_events()
	assert_true(_has(events, DuelEvent.Type.DRAW_CANCELLED))
	assert_false(_has(events, DuelEvent.Type.PHASE_CHANGE))
	assert_eq(m.foe_hp, 20.0)
	assert_eq(m.phase, 0)


func test_heal_is_capped_at_max_hp() -> void:
	var foe: FoeData = _boss([[0]], 48.0)
	foe.phase_heal = 0.9
	var m: DuelModel = _model(foe)
	_perfects(m, FIRST_IMPACT, [0.0])
	var heal: DuelEvent = _first(_draw_through(m), DuelEvent.Type.HEAL)
	assert_almost_eq(heal.amount, 16.0, 0.000001, "only the HP actually restored")
	assert_eq(m.foe_hp, 48.0)


func test_akaoni_resource() -> void:
	assert_eq(AKAONI.display_name, "Akaoni Warlord")
	assert_eq(AKAONI.foe_index, 5)
	assert_eq(AKAONI.rank, FoeData.Rank.BOSS)
	assert_eq(AKAONI.hp, 600000.0)
	assert_eq([AKAONI.gap_min, AKAONI.gap_max, AKAONI.lead], [0.5, 0.85, 0.72])
	assert_eq(AKAONI.phrases.size(), 3)
	assert_eq(AKAONI.phrases[0], PackedFloat64Array([0, 0.22, 0.44]))
	assert_eq(AKAONI.phrases[1], PackedFloat64Array([0, 0.17, 0.34, 0.51]))
	assert_eq(AKAONI.phrases[2], PackedFloat64Array([0, 0.3, 0.46, 0.62, 0.92]))
	assert_eq(AKAONI.red_chance, 0.22)
	assert_eq(AKAONI.strike_scale, 1.6)
	assert_eq(AKAONI.phase_count, 3)
	assert_eq(AKAONI.phase_heal, 0.3)


func test_akaoni_thresholds_are_exact() -> void:
	var m: DuelModel = _model(AKAONI)
	assert_eq(m.phase_threshold(1), 400000.0)
	assert_eq(m.phase_threshold(2), 200000.0)


func test_akaoni_is_the_act1_boss() -> void:
	assert_eq(ACT1.boss, AKAONI)
