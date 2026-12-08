extends GutTest
## Sprite frames are picked from duel-clock time (P2.27, ADR 0002, ADR 0007): loops wrap,
## one-shots hold the last frame, wind-ups spread their frames evenly over the strike lead.


func test_loop_wraps() -> void:
	assert_eq(SpriteClock.loop_frame(4, 8.0, 0.0), 0)
	assert_eq(SpriteClock.loop_frame(4, 8.0, 0.124), 0)
	assert_eq(SpriteClock.loop_frame(4, 8.0, 0.125), 1)
	assert_eq(SpriteClock.loop_frame(4, 8.0, 0.5), 0)
	assert_eq(SpriteClock.loop_frame(4, 8.0, 0.875), 3)


func test_once_holds_last_frame() -> void:
	assert_eq(SpriteClock.once_frame(3, 10.0, 0.0), 0)
	assert_eq(SpriteClock.once_frame(3, 10.0, 0.25), 2)
	assert_eq(SpriteClock.once_frame(3, 10.0, 5.0), 2)


func test_spread_divides_the_lead_evenly() -> void:
	assert_eq(SpriteClock.spread_frame(4, 0.0, 0.8), 0)
	assert_eq(SpriteClock.spread_frame(4, 0.19, 0.8), 0)
	assert_eq(SpriteClock.spread_frame(4, 0.2, 0.8), 1)
	assert_eq(SpriteClock.spread_frame(4, 0.6, 0.8), 3)


func test_spread_holds_last_frame_at_and_after_the_lead() -> void:
	assert_eq(SpriteClock.spread_frame(4, 0.8, 0.8), 3)
	assert_eq(SpriteClock.spread_frame(4, 2.0, 0.8), 3)


func test_negative_time_and_zero_duration_are_safe() -> void:
	assert_eq(SpriteClock.loop_frame(4, 8.0, -1.0), 0)
	assert_eq(SpriteClock.once_frame(4, 8.0, -1.0), 0)
	assert_eq(SpriteClock.spread_frame(4, -1.0, 0.8), 0)
	assert_eq(SpriteClock.spread_frame(4, 0.1, 0.0), 3)


func test_single_or_no_frame_is_zero() -> void:
	assert_eq(SpriteClock.loop_frame(1, 8.0, 3.3), 0)
	assert_eq(SpriteClock.spread_frame(0, 0.3, 0.8), 0)
