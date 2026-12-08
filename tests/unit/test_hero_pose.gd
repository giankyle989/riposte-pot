extends GutTest
## Hero pose (P2.28): which hero animation shows, picked from core events and duel-clock time.
## Draw beats hit, hit beats dodge, dodge beats parry, parry beats idle. Shows nothing it
## decides: every pose follows a core event or state.

const T: DuelEvent.Type = DuelEvent.Type.PARRY_GOOD


func _pose(events: Array) -> HeroPose:
	var pose: HeroPose = HeroPose.new()
	for e: Array in events:
		pose.on_event(e[0], e[1])
	return pose


func test_idle_by_default_and_loops() -> void:
	var pose: HeroPose = HeroPose.new()
	assert_eq(pose.pose(0.0, false, false), &"idle")
	assert_eq(pose.frame(&"idle", 2, 0.0, 0.0), 0)
	assert_eq(pose.frame(&"idle", 2, 1.0 / HeroPose.IDLE_FPS, 0.0), 1)


func test_parry_shows_after_any_parry_press() -> void:
	for type: DuelEvent.Type in [
		DuelEvent.Type.PARRY_GOOD, DuelEvent.Type.PARRY_PERFECT, DuelEvent.Type.WHIFF
	]:
		var pose: HeroPose = _pose([[type, 1.0]])
		assert_eq(pose.pose(1.1, false, false), &"parry")
		assert_eq(pose.pose(1.0 + HeroPose.PARRY_SHOW, false, false), &"idle")


func test_parry_frames_strike_then_hold() -> void:
	var pose: HeroPose = _pose([[T, 1.0]])
	assert_eq(pose.frame(&"parry", 2, 1.0, 0.0), 0)
	assert_eq(pose.frame(&"parry", 2, 1.0 + 1.0 / HeroPose.PARRY_FPS, 0.0), 1)
	assert_eq(pose.frame(&"parry", 2, 1.2, 0.0), 1)


func test_hit_and_bust_show_hit() -> void:
	for type: DuelEvent.Type in [DuelEvent.Type.HIT, DuelEvent.Type.BUST]:
		var pose: HeroPose = _pose([[type, 2.0]])
		assert_eq(pose.pose(2.1, false, false), &"hit")
		assert_eq(pose.pose(2.0 + HeroPose.HIT_SHOW, false, false), &"idle")


func test_hit_beats_parry() -> void:
	var pose: HeroPose = _pose([[T, 2.0], [DuelEvent.Type.HIT, 2.05]])
	assert_eq(pose.pose(2.1, false, false), &"hit")


func test_dodge_shows_while_evasive_and_beats_parry() -> void:
	var pose: HeroPose = _pose([[T, 3.0], [DuelEvent.Type.DODGE, 3.0]])
	assert_eq(pose.pose(3.1, false, true), &"dodge")
	assert_eq(pose.frame(&"dodge", 2, 3.0, 0.0), 0)
	assert_eq(pose.frame(&"dodge", 2, 3.0 + 1.0 / HeroPose.DODGE_FPS, 0.0), 1)


func test_draw_beats_everything_and_spreads_over_the_cinematic() -> void:
	var pose: HeroPose = _pose([[DuelEvent.Type.HIT, 4.0]])
	assert_eq(pose.pose(4.05, true, true), &"draw")
	var whole: float = Tuning.DRAW_CINEMATIC_DURATION
	assert_eq(pose.frame(&"draw", 3, 4.05, 0.0), 0)
	assert_eq(pose.frame(&"draw", 3, 4.05, whole / 3.0), 1)
	assert_eq(pose.frame(&"draw", 3, 4.05, whole * 0.9), 2)
	assert_eq(pose.frame(&"draw", 3, 4.05, whole), 2)


func test_other_events_change_nothing() -> void:
	var pose: HeroPose = _pose([[DuelEvent.Type.PHRASE_START, 1.0]])
	assert_eq(pose.pose(1.05, false, false), &"idle")


func test_hero_sprite_has_every_state() -> void:
	var hero: SpriteSet = SpriteLibrary.all()[&"hero"]
	assert_eq(hero.errors(), PackedStringArray())
	for state: StringName in [&"idle", &"parry", &"dodge", &"draw", &"hit"]:
		assert_gt(hero.frame_count(state), 0, String(state))
