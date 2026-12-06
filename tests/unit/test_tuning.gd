extends GutTest


func test_parry_windows_match_spec() -> void:
	assert_eq(Tuning.PARRY_GOOD_WINDOW, 0.14)
	assert_eq(Tuning.PARRY_PERFECT_WINDOW, 0.06)


func test_perfect_window_inside_good_window() -> void:
	assert_lt(Tuning.PARRY_PERFECT_WINDOW, Tuning.PARRY_GOOD_WINDOW)


func test_draw_damage_lands_before_cinematic_ends() -> void:
	assert_lt(Tuning.DRAW_DAMAGE_DELAY, Tuning.DRAW_CINEMATIC_DURATION)
