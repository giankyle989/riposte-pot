extends GutTest
## Hit stop and slow motion turn real frame time into duel time (ADR 0002).


func test_normal_frame_passes_through() -> void:
	var t: DuelTime = DuelTime.new()
	assert_almost_eq(t.step(0.016), 0.016, 0.000001)


func test_frame_is_clamped() -> void:
	var t: DuelTime = DuelTime.new()
	assert_almost_eq(t.step(1.0), Tuning.MAX_FRAME_DT, 0.000001)


func test_hit_stop_freezes_then_releases() -> void:
	var t: DuelTime = DuelTime.new()
	t.hit_stop(0.05)
	assert_eq(t.step(0.03), 0.0)
	assert_almost_eq(t.step(0.03), 0.01, 0.000001, "the rest of the frame after the stop runs")
	assert_almost_eq(t.step(0.03), 0.03, 0.000001)


func test_hit_stops_take_max_not_sum() -> void:
	var t: DuelTime = DuelTime.new()
	t.hit_stop(0.06)
	t.hit_stop(0.1)
	t.hit_stop(0.05)
	for i: int in 4:
		assert_eq(t.step(0.025), 0.0)
	assert_almost_eq(t.step(0.025), 0.025, 0.000001, "0.1 s stop, not 0.21")


func test_slow_motion_scales_dt() -> void:
	var t: DuelTime = DuelTime.new()
	t.slow_motion(0.2)
	assert_almost_eq(t.step(0.03), 0.03 * Tuning.SLOWMO_SCALE, 0.000001)


func test_hit_stop_overrides_and_slow_motion_resumes() -> void:
	var t: DuelTime = DuelTime.new()
	t.slow_motion(0.03)
	t.hit_stop(0.03)
	assert_eq(t.step(0.03), 0.0, "hit stop wins")
	assert_almost_eq(t.step(0.03), 0.03 * Tuning.SLOWMO_SCALE, 0.000001, "slow motion resumes")
	assert_almost_eq(t.step(0.03), 0.03, 0.000001)


func test_slow_motion_can_be_turned_off() -> void:
	var t: DuelTime = DuelTime.new()
	t.slow_motion_enabled = false
	t.slow_motion(0.2)
	assert_almost_eq(t.step(0.03), 0.03, 0.000001)
