extends GutTest
## Duel music (P2.34): a calm and an intense loop play together; the mix follows how close the
## pot is to the kill line, with equal power so the sum stays level.


func _foe(rank: FoeData.Rank) -> FoeData:
	var foe: FoeData = FoeData.new()
	foe.rank = rank
	return foe


func test_intensity_is_draw_damage_over_target_clamped() -> void:
	assert_eq(DuelMusic.intensity(0.0, 60.0), 0.0)
	assert_almost_eq(DuelMusic.intensity(30.0, 60.0), 0.5, 0.0001)
	assert_eq(DuelMusic.intensity(90.0, 60.0), 1.0, "past the kill line stays full")
	assert_eq(DuelMusic.intensity(10.0, 0.0), 1.0, "a dead target reads as full")


func test_empty_pot_is_all_calm_and_kill_line_all_intense() -> void:
	assert_almost_eq(DuelMusic.calm_gain(0.0), 1.0, 0.0001)
	assert_almost_eq(DuelMusic.intense_gain(0.0), 0.0, 0.0001)
	assert_almost_eq(DuelMusic.calm_gain(1.0), 0.0, 0.0001)
	assert_almost_eq(DuelMusic.intense_gain(1.0), 1.0, 0.0001)


func test_crossfade_keeps_equal_power() -> void:
	for x: float in [0.1, 0.25, 0.5, 0.8]:
		var power: float = pow(DuelMusic.calm_gain(x), 2) + pow(DuelMusic.intense_gain(x), 2)
		assert_almost_eq(power, 1.0, 0.0001)


func test_regular_foes_use_fight_action_and_elites_and_bosses_no_defeat() -> void:
	assert_eq(DuelMusic.intense_track(_foe(FoeData.Rank.REGULAR)), DuelMusic.FIGHT_ACTION)
	assert_eq(DuelMusic.intense_track(_foe(FoeData.Rank.ELITE)), DuelMusic.NO_DEFEAT)
	assert_eq(DuelMusic.intense_track(_foe(FoeData.Rank.BOSS)), DuelMusic.NO_DEFEAT)


func test_smoothing_moves_toward_the_target_without_overshoot() -> void:
	assert_almost_eq(DuelMusic.approach(0.0, 1.0, 0.1), 0.1 * DuelMusic.RISE_RATE, 0.0001)
	assert_eq(DuelMusic.approach(0.9, 1.0, 1.0), 1.0)
	assert_eq(DuelMusic.approach(0.5, 0.0, 10.0), 0.0)
	assert_lt(DuelMusic.approach(1.0, 0.0, 0.1), 1.0, "falls after a bust")
