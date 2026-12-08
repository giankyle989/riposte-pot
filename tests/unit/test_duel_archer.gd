extends DuelTestCase
## Ashigaru Archer (P2.8): no new rule; its twist is a 25% red (unparryable) chance, so red
## arrows force dodges, and a dodge banks nothing. Strikes deal 10 x 1.6^2 x 1.0 = 25.6.

const ARCHER: FoeData = preload("res://data/foes/ashigaru_archer.tres")
const ACT1: ActMapData = preload("res://data/acts/act1.tres")


func test_archer_resource() -> void:
	assert_eq(ARCHER.display_name, "Ashigaru Archer")
	assert_eq(ARCHER.foe_index, 2)
	assert_eq(ARCHER.rank, FoeData.Rank.REGULAR)
	assert_eq(ARCHER.hp, 1200.0)
	assert_eq([ARCHER.gap_min, ARCHER.gap_max, ARCHER.lead], [0.8, 1.2, 1.1])
	assert_eq(ARCHER.phrases.size(), 2)
	assert_eq(ARCHER.phrases[0], PackedFloat64Array([0]))
	assert_eq(ARCHER.phrases[1], PackedFloat64Array([0, 0.45]))
	assert_eq(ARCHER.red_chance, 0.25)
	assert_eq(ARCHER.strike_scale, 1.0)
	assert_eq(ARCHER.whiff_pot_mult, 1.0, "no whiff twist")


func test_archer_strike_damage() -> void:
	var m: DuelModel = _model(ARCHER)
	_go_to(m, Tuning.DUEL_FIRST_PHRASE_DELAY + 0.01)
	assert_almost_eq(m.strikes[0].damage, 25.6, 0.000001)


## Every strike rolls red at 25%. A long seeded duel with HP to spare samples many strikes.
func test_about_a_quarter_of_arrows_are_red() -> void:
	var red: int = 0
	var total: int = 0
	for s: int in 20:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = s
		var m: DuelModel = DuelModel.new(ARCHER, rng, 100000, 100000)
		var seen: Dictionary = {}
		for step: int in 600:
			m.advance(0.25)
			for strike: DuelStrike in m.strikes:
				if not seen.has(strike.id):
					seen[strike.id] = true
					total += 1
					red += 1 if strike.red else 0
	assert_gt(total, 1000, "enough arrows")
	assert_almost_eq(float(red) / total, 0.25, 0.03)


func test_archer_joins_act1_after_the_masked_duelist() -> void:
	var names: Array[String] = []
	for foe: FoeData in ACT1.duel_foes:
		names.append(foe.display_name)
	assert_eq(names.slice(0, 3), ["Ronin", "Masked Duelist", "Ashigaru Archer"] as Array[String])


## Two reds 0.45 s apart: a dodge 0.1 s early leaves the cooldown free in time for the second.
func test_back_to_back_red_arrows_can_both_be_dodged() -> void:
	var m: DuelModel = _model(_foe([[0, 0.45]], 1.0))
	_go_to(m, FIRST_IMPACT - 0.1)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT - 0.1 + Tuning.DODGE_COOLDOWN)
	m.press_dodge()
	_go_to(m, FIRST_IMPACT + 1.0)
	var events: Array[DuelEvent] = m.take_events()
	var dodged: int = 0
	for e: DuelEvent in events:
		dodged += 1 if e.type == DuelEvent.Type.DODGED else 0
	assert_eq(dodged, 2)
	assert_false(_has(events, DuelEvent.Type.HIT))
	assert_eq(m.hero_hp, 5)
