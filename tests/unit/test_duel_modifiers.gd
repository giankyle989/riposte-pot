extends DuelTestCase
## Modifier pipeline (P2.12, PROJECT_CONTEXT "Modifier rules"): windows = (base + additive) x
## blade, with additive charms on the good window only; parry multipliers (charm override, then
## the Cursed transform last); draw_mult on draw damage; gold multipliers on the final reward.

const KATANA: BladeData = preload("res://data/blades/katana.tres")


func _blade(window: float, draw: float, growth: float) -> BladeData:
	var blade: BladeData = BladeData.new()
	blade.window_mult = window
	blade.draw_mult = draw
	blade.ki_growth_mult = growth
	return blade


func _mods(add: float = 0.0, window: float = 1.0) -> DuelModifiers:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.good_window_add = add
	mods.window_mult = window
	return mods


# --- DuelModifiers ---


func test_neutral_modifiers_are_the_base_rules() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	assert_eq(mods.good_window(), Tuning.PARRY_GOOD_WINDOW)
	assert_eq(mods.perfect_window(), Tuning.PARRY_PERFECT_WINDOW)
	assert_eq(mods.parry_mult(false), Tuning.PARRY_GOOD_MULT)
	assert_eq(mods.parry_mult(true), Tuning.PARRY_PERFECT_MULT)
	assert_eq(mods.draw_mult, 1.0)
	assert_eq(mods.gold(37), 37)


func test_additive_window_charm_widens_only_the_good_window() -> void:
	var mods: DuelModifiers = _mods(0.03)
	assert_almost_eq(mods.good_window(), 0.17, 0.000001)
	assert_almost_eq(mods.perfect_window(), 0.06, 0.000001)


func test_blade_window_mult_applies_after_the_additive() -> void:
	var mods: DuelModifiers = _mods(0.03, 0.8)
	assert_almost_eq(mods.good_window(), 0.136, 0.000001)
	assert_almost_eq(mods.perfect_window(), 0.048, 0.000001)


func test_cursed_transform_on_the_base_multipliers() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(_blade(1.0, 1.0, 1.5), [])
	assert_almost_eq(mods.parry_mult(false), 1.375, 0.000001)
	assert_almost_eq(mods.parry_mult(true), 1.9, 0.000001)


func test_cursed_transform_comes_after_a_charm_override() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(_blade(1.0, 1.0, 1.5), [])
	mods.perfect_mult = 2.0
	assert_almost_eq(mods.parry_mult(true), 2.5, 0.000001)


func test_gold_multiplier_doubles_the_whole_reward_and_floors_once() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.gold_mult = 2.0
	assert_eq(mods.gold(16), 32)
	mods.gold_mult = 1.5
	assert_eq(mods.gold(15), 22)


func test_katana_build_is_neutral() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(KATANA, [])
	assert_eq(mods.good_window(), Tuning.PARRY_GOOD_WINDOW)
	assert_eq(mods.window_mult, 1.0)
	assert_eq(mods.draw_mult, 1.0)
	assert_eq(mods.ki_growth_mult, 1.0)


func test_build_copies_the_blade() -> void:
	var mods: DuelModifiers = DuelModifiers.for_build(_blade(0.8, 2.0, 1.5), [])
	assert_eq([mods.window_mult, mods.draw_mult, mods.ki_growth_mult], [0.8, 2.0, 1.5])


func test_overkill_gold_floors_once_after_gold_mult() -> void:
	var mods: DuelModifiers = DuelModifiers.new()
	mods.gold_mult = 1.5
	# 10 x 1.55 = 15.5, x1.5 = 23.25 -> 23 (flooring twice would give 22).
	assert_eq(mods.overkill_gold(FoeData.Rank.REGULAR, 5.5, 10.0), 23)
