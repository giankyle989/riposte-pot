extends DuelTestCase
## The four omens (P2.17, owner approved 2026-12-08); each lasts the one duel it is armed for.
## Coin: the first draw deals x3 or x0.5 (50/50 on the duel RNG; the kill line ignores it).
## Double Stakes: the foe has x2 HP and pays x2 gold. Five-Fold: the first draw deals x5, but the
## first hit that costs HP costs 3 (plus Blood Price; Paper Ward cannot lower it). Thin Edge:
## parry growth x2, both windows x0.75.

const BIG_HP: float = 1000000.0
const COIN: OmenData = preload("res://data/omens/coin.tres")
const DOUBLE_STAKES: OmenData = preload("res://data/omens/double_stakes.tres")
const FIVE_FOLD: OmenData = preload("res://data/omens/five_fold.tres")
const THIN_EDGE: OmenData = preload("res://data/omens/thin_edge.tres")
const PAPER_WARD: CharmData = preload("res://data/charms/first_bust.tres")
const BLOOD_PRICE: CharmData = preload("res://data/charms/blood_price.tres")


func _with(omen: OmenData, charms: Array[CharmData] = []) -> DuelModifiers:
	return DuelModifiers.for_build(null, charms, omen)


func _draw_now(m: DuelModel) -> Array[DuelEvent]:
	m.take_events()
	m.press_draw()
	_go_to(m, m.clock + Tuning.DRAW_CINEMATIC_DURATION + 0.01)
	return m.take_events()


func _miss(m: DuelModel, at: float) -> Array[DuelEvent]:
	m.take_events()
	_go_to(m, at + Tuning.PARRY_GOOD_WINDOW + 0.01)
	return m.take_events()


func test_omen_data_values() -> void:
	assert_eq(COIN.coin_chance, 0.5)
	assert_eq(COIN.coin_win_mult, 3.0)
	assert_eq(COIN.coin_lose_mult, 0.5)
	assert_eq(DOUBLE_STAKES.foe_hp_mult, 2.0)
	assert_eq(DOUBLE_STAKES.gold_mult, 2.0)
	assert_eq(FIVE_FOLD.first_draw_mult, 5.0)
	assert_eq(FIVE_FOLD.first_hit_hp, 3)
	assert_eq(THIN_EDGE.ki_growth_mult, 2.0)
	assert_eq(THIN_EDGE.window_mult, 0.75)
	for omen: OmenData in [COIN, DOUBLE_STAKES, FIVE_FOLD, THIN_EDGE]:
		assert_ne(omen.id, &"")
		assert_ne(omen.display_name, "")
		assert_ne(omen.description, "")


func test_no_omen_changes_nothing() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _with(null))
	assert_eq(m.foe_max_hp, 60.0)
	m.ki = 100.0
	assert_eq(m.draw_damage(), 100.0)


# --- Coin ---


func test_coin_first_draw_is_x3_or_half() -> void:
	var seen: Dictionary = {}
	for seed_value: int in 40:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed_value
		var m: DuelModel = DuelModel.new(_foe([[0]], 0.0, BIG_HP), rng, 5, 5, _with(COIN))
		m.ki = 400.0
		var hit: DuelEvent = _first(_draw_now(m), DuelEvent.Type.DRAW_DAMAGE)
		seen[hit.amount] = true
	assert_eq(seen.keys().size(), 2)
	assert_true(seen.has(1200.0))
	assert_true(seen.has(200.0))


func test_coin_result_is_told_and_seeded() -> void:
	var a: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(COIN))
	var b: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(COIN))
	a.ki = 400.0
	b.ki = 400.0
	var coin_a: DuelEvent = _first(_draw_now(a), DuelEvent.Type.OMEN_COIN)
	var coin_b: DuelEvent = _first(_draw_now(b), DuelEvent.Type.OMEN_COIN)
	assert_not_null(coin_a)
	assert_true(coin_a.amount == 3.0 or coin_a.amount == 0.5)
	assert_eq(coin_a.amount, coin_b.amount)


func test_coin_only_on_the_first_draw() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(COIN))
	m.ki = 400.0
	_draw_now(m)
	m.ki = 400.0
	var events: Array[DuelEvent] = _draw_now(m)
	assert_false(_has(events, DuelEvent.Type.OMEN_COIN))
	assert_eq(_first(events, DuelEvent.Type.DRAW_DAMAGE).amount, 400.0)


func test_kill_line_ignores_the_coin() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _with(COIN))
	m.ki = 59.0
	assert_false(m.kill_reached())
	assert_eq(m.draw_damage(), 59.0)


# --- Double Stakes ---


func test_double_stakes_doubles_foe_hp() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _with(DOUBLE_STAKES))
	assert_eq(m.foe_max_hp, 120.0)
	assert_eq(m.foe_hp, 120.0)
	assert_eq(m.target_hp(), 120.0)


func test_double_stakes_doubles_each_twin() -> void:
	var foe: FoeData = _foe([[0]])
	foe.bodies = 2
	var m: DuelModel = _model(foe, 5, _with(DOUBLE_STAKES))
	assert_eq(m.bodies.hp, [60.0, 60.0])


func test_double_stakes_gold() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _with(DOUBLE_STAKES))
	m.ki = 200.0
	# Excess 80 on 120: floor(10 x (1 + 0.667) x 2) = 33.
	assert_eq(_first(_draw_now(m), DuelEvent.Type.FOE_DEFEATED).gold, 33)


func test_double_stakes_leaves_strike_damage() -> void:
	var m: DuelModel = _model(_foe([[0]]), 5, _with(DOUBLE_STAKES))
	_go_to(m, FIRST_IMPACT - 0.5)
	assert_eq(m.strikes[0].damage, Tuning.STRIKE_BASE_DAMAGE)


# --- Five-Fold ---


func test_five_fold_first_draw_and_kill_line() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(FIVE_FOLD))
	m.ki = 300.0
	assert_eq(m.draw_damage(), 1500.0)
	assert_eq(_first(_draw_now(m), DuelEvent.Type.DRAW_DAMAGE).amount, 1500.0)
	m.ki = 300.0
	assert_eq(m.draw_damage(), 300.0)


func test_five_fold_first_hit_costs_three() -> void:
	var m: DuelModel = _model(_foe([[0, 1.0]], 0.0, BIG_HP), 5, _with(FIVE_FOLD))
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.HIT).hp_lost, 3)
	assert_eq(_first(_miss(m, FIRST_IMPACT + 1.0), DuelEvent.Type.HIT).hp_lost, 1)
	assert_eq(m.hero_hp, 1)


func test_five_fold_first_bust_costs_three() -> void:
	var m: DuelModel = _model(_foe([[0]], 0.0, BIG_HP), 5, _with(FIVE_FOLD))
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).hp_lost, 3)


func test_five_fold_hit_beats_paper_ward_and_takes_blood_price() -> void:
	var m: DuelModel = _model(
		_foe([[0]], 0.0, BIG_HP), 5, _with(FIVE_FOLD, [PAPER_WARD, BLOOD_PRICE])
	)
	m.ki = 50.0
	assert_eq(_first(_miss(m, FIRST_IMPACT), DuelEvent.Type.BUST).hp_lost, 4)


# --- Thin Edge ---


func test_thin_edge_numbers() -> void:
	var mods: DuelModifiers = _with(THIN_EDGE)
	assert_almost_eq(mods.good_window(), 0.105, 0.000001)
	assert_almost_eq(mods.perfect_window(), 0.045, 0.000001)
	assert_almost_eq(mods.parry_mult(false), 1.5, 0.000001)
	assert_almost_eq(mods.parry_mult(true), 2.2, 0.000001)


func test_thin_edge_with_cursed() -> void:
	var cursed: BladeData = BladeData.new()
	cursed.ki_growth_mult = 1.5
	var mods: DuelModifiers = DuelModifiers.for_build(cursed, [], THIN_EDGE)
	assert_almost_eq(mods.parry_mult(true), 2.8, 0.000001)
