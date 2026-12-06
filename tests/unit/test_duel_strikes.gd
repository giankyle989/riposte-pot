extends DuelTestCase
## Duel rules: phrases, strikes, getting hit and dodge (docs/PROJECT_CONTEXT.md, "The duel").

# --- Phrases and strikes ---


func test_first_phrase_starts_after_delay() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	m.advance(Tuning.DUEL_FIRST_PHRASE_DELAY)
	assert_eq(m.strikes.size(), 0, "a moment at T is handled only once the clock passes T")
	m.advance(0.01)
	assert_eq(m.strikes.size(), 1)
	assert_almost_eq(m.strikes[0].impact_time, FIRST_IMPACT, 0.000001)
	assert_true(_has(m.take_events(), DuelEvent.Type.PHRASE_START))


func test_phrase_offsets_set_impacts() -> void:
	var m: DuelModel = _model(_foe([[0, 0.26, 0.52]]))
	_go_to(m, Tuning.DUEL_FIRST_PHRASE_DELAY + 0.1)
	assert_eq(m.strikes.size(), 3)
	assert_almost_eq(m.strikes[2].impact_time, FIRST_IMPACT + 0.52, 0.000001)


func test_strike_damage_grows_with_foe_index() -> void:
	var foe: FoeData = _foe([[0]])
	foe.foe_index = 2
	foe.strike_scale = 1.5
	var m: DuelModel = _model(foe)
	_go_to(m, Tuning.DUEL_FIRST_PHRASE_DELAY + 0.1)
	assert_almost_eq(m.strikes[0].damage, 10.0 * 1.6 * 1.6 * 1.5, 0.000001)


func test_advance_is_split_invariant() -> void:
	var foe: FoeData = _foe([[0, 0.3]])
	var whole: DuelModel = _model(foe)
	whole.advance(4.0)
	var split: DuelModel = _model(foe)
	for i: int in 400:
		split.advance(0.01)
	assert_eq(_types(split.take_events()), _types(whole.take_events()))
	assert_eq(split.hero_hp, whole.hero_hp)


func test_ronin_resource_loads() -> void:
	var ronin: FoeData = load("res://data/foes/ronin.tres") as FoeData
	assert_not_null(ronin)
	assert_eq(ronin.hp, 60.0)
	assert_eq(ronin.phrases.size(), 3)
	assert_eq(ronin.phrases[2], PackedFloat64Array([0.0, 0.4]))


# --- Getting hit ---


func test_unparried_strike_hits_late() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW - 0.001)
	assert_eq(m.hero_hp, 5, "still parryable inside the window")
	_go_to(m, FIRST_IMPACT + Tuning.PARRY_GOOD_WINDOW + 0.001)
	var hit: DuelEvent = _first(m.take_events(), DuelEvent.Type.HIT)
	assert_eq(hit.cause, DuelEvent.Cause.LATE)
	assert_eq(m.hero_hp, 5 - Tuning.HIT_HP_LOSS)


func test_hit_with_ki_is_a_bust() -> void:
	var m: DuelModel = _model(_foe([[0, 0.5]]))
	_go_to(m, FIRST_IMPACT)
	m.press_parry()
	_go_to(m, FIRST_IMPACT + 0.5 + Tuning.PARRY_GOOD_WINDOW + 0.01)
	var bust: DuelEvent = _first(m.take_events(), DuelEvent.Type.BUST)
	assert_not_null(bust)
	assert_almost_eq(bust.amount, 16.0, 0.000001, "amount is the Ki lost")
	assert_eq(m.ki, 0.0)
	assert_eq(m.hero_hp, 5 - Tuning.BUST_HP_LOSS)
	assert_eq(m.streak, 0)


func test_hero_death_loses_duel() -> void:
	var m: DuelModel = _model(_foe([[0]]), 1)
	_go_to(m, FIRST_IMPACT + 0.2)
	assert_true(_has(m.take_events(), DuelEvent.Type.HERO_DEFEATED))
	assert_eq(m.state, DuelModel.State.LOST)


# --- Dodge ---


func test_dodge_avoids_strike_and_ignores_parry() -> void:
	var m: DuelModel = _model(_foe([[0]], 1.0))
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_dodge()
	assert_true(m.is_evasive())
	m.take_events()
	m.press_parry()
	assert_eq(m.take_events().size(), 0, "parry while evasive is ignored")
	_go_to(m, FIRST_IMPACT + 0.5)
	assert_true(_has(m.take_events(), DuelEvent.Type.DODGED))
	assert_eq(m.hero_hp, 5)


func test_dodge_cooldown_counts_from_press() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, 0.2)
	m.press_dodge()
	_go_to(m, 0.2 + Tuning.DODGE_COOLDOWN - 0.01)
	m.take_events()
	m.press_dodge()
	assert_false(_has(m.take_events(), DuelEvent.Type.DODGE))
	_go_to(m, 0.2 + Tuning.DODGE_COOLDOWN + 0.01)
	m.press_dodge()
	assert_true(_has(m.take_events(), DuelEvent.Type.DODGE))


func test_dodge_allowed_during_whiff_lockout() -> void:
	var m: DuelModel = _model(_foe([[0]]))
	_go_to(m, 0.2)
	m.press_parry()
	m.press_dodge()
	assert_true(m.is_evasive())
