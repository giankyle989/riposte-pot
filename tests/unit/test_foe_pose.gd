extends GutTest
## Foe pose (P2.29): which foe animation shows, per body, from core strikes, events and the
## duel clock. Death beats hit, hit beats wind-up, wind-up beats attack, attack beats idle.
## Wind-up frames spread over the strike's lead (the tell); the pose decides nothing.
## A boss phase change (P2.30) plays a roar for the rest of the draw cinematic.


func _strike(id: int, impact: float, lead: float, body: int = 0) -> DuelStrike:
	var s: DuelStrike = DuelStrike.new(id, impact, lead, false, 10.0)
	s.body = body
	return s


func _event(type: DuelEvent.Type, strike_id: int = -1, body: int = 0) -> DuelEvent:
	var e: DuelEvent = DuelEvent.new(type)
	e.strike_id = strike_id
	e.body = body
	return e


func test_idle_by_default() -> void:
	var pose: FoePose = FoePose.new(1)
	var none: Array[DuelStrike] = []
	assert_eq(pose.pose(0, 0.5, none), &"idle")
	assert_eq(pose.frame(0, &"idle", 2, 0.0, none), 0)
	assert_eq(pose.frame(0, &"idle", 2, 1.0 / FoePose.IDLE_FPS, none), 1)


func test_wind_up_spreads_over_the_lead() -> void:
	var pose: FoePose = FoePose.new(1)
	var strikes: Array[DuelStrike] = [_strike(1, 2.0, 0.9)]
	assert_eq(pose.pose(0, 1.0, strikes), &"idle", "before the tell")
	assert_eq(pose.pose(0, 1.1, strikes), &"wind_up", "the tell starts at impact - lead")
	assert_eq(pose.frame(0, &"wind_up", 3, 1.1, strikes), 0)
	assert_eq(pose.frame(0, &"wind_up", 3, 1.4, strikes), 1)
	assert_eq(pose.frame(0, &"wind_up", 3, 1.7, strikes), 2)
	assert_eq(pose.frame(0, &"wind_up", 3, 1.99, strikes), 2)


func test_wind_up_follows_the_strike_nearest_impact() -> void:
	var pose: FoePose = FoePose.new(1)
	var strikes: Array[DuelStrike] = [_strike(1, 2.0, 1.0), _strike(2, 2.4, 1.0)]
	assert_eq(pose.frame(0, &"wind_up", 4, 1.5, strikes), 2, "strike 1 is half way")


func test_resolved_strike_shows_the_attack() -> void:
	var pose: FoePose = FoePose.new(1)
	var strike: DuelStrike = _strike(7, 2.0, 0.9)
	var strikes: Array[DuelStrike] = [strike]
	pose.watch(strikes)
	strike.resolved = true
	for type: DuelEvent.Type in [
		DuelEvent.Type.PARRY_GOOD,
		DuelEvent.Type.PARRY_PERFECT,
		DuelEvent.Type.HIT,
		DuelEvent.Type.DODGED,
	]:
		pose.on_event(_event(type, 7), 2.0)
		assert_eq(pose.pose(0, 2.05, strikes), &"attack")
		assert_eq(pose.pose(0, 2.0 + FoePose.ATTACK_SHOW, strikes), &"idle")


func test_wind_up_beats_a_finished_attack() -> void:
	var pose: FoePose = FoePose.new(1)
	var first: DuelStrike = _strike(1, 2.0, 0.5)
	var second: DuelStrike = _strike(2, 2.3, 0.5)
	var strikes: Array[DuelStrike] = [first, second]
	pose.watch(strikes)
	first.resolved = true
	pose.on_event(_event(DuelEvent.Type.PARRY_GOOD, 1), 2.0)
	assert_eq(pose.pose(0, 2.05, strikes), &"wind_up")


func test_draw_damage_shows_hit_on_that_body() -> void:
	var pose: FoePose = FoePose.new(2)
	var none: Array[DuelStrike] = []
	pose.on_event(_event(DuelEvent.Type.DRAW_DAMAGE, -1, 1), 3.0)
	assert_eq(pose.pose(1, 3.1, none), &"hit")
	assert_eq(pose.pose(0, 3.1, none), &"idle")
	assert_eq(pose.pose(1, 3.0 + FoePose.HIT_SHOW, none), &"idle")


func test_death_holds_its_last_frame() -> void:
	var pose: FoePose = FoePose.new(1)
	var none: Array[DuelStrike] = []
	pose.on_event(_event(DuelEvent.Type.DRAW_DAMAGE), 4.0)
	pose.on_event(_event(DuelEvent.Type.FOE_DEFEATED), 4.0)
	assert_eq(pose.pose(0, 4.1, none), &"death")
	assert_eq(pose.frame(0, &"death", 3, 4.0, none), 0)
	assert_eq(pose.frame(0, &"death", 3, 9.0, none), 2)


func test_one_twin_falls_alone() -> void:
	var pose: FoePose = FoePose.new(2)
	var none: Array[DuelStrike] = []
	pose.on_event(_event(DuelEvent.Type.BODY_DEFEATED, -1, 0), 5.0)
	assert_eq(pose.pose(0, 5.1, none), &"death")
	assert_eq(pose.pose(1, 5.1, none), &"idle")


func test_other_bodies_strikes_are_ignored() -> void:
	var pose: FoePose = FoePose.new(2)
	var strikes: Array[DuelStrike] = [_strike(1, 2.0, 1.0, 1)]
	assert_eq(pose.pose(0, 1.5, strikes), &"idle")
	assert_eq(pose.pose(1, 1.5, strikes), &"wind_up")


func test_silhouette_is_opaque_white_where_the_sprite_is() -> void:
	var sprite_set: SpriteSet = SpriteSet.new({"idle": [[".a.", "aaa"]]}, {"a": Color("102030")})
	var img: Image = sprite_set.silhouette(&"idle", 0).get_image()
	assert_eq(img.get_pixel(1, 0), Color(1, 1, 1, 1))
	assert_eq(img.get_pixel(0, 0).a, 0.0)


func test_phase_change_roars_until_the_draw_ends() -> void:
	var pose: FoePose = FoePose.new(1)
	var none: Array[DuelStrike] = []
	var show: float = Tuning.DRAW_CINEMATIC_DURATION - Tuning.DRAW_DAMAGE_DELAY
	assert_almost_eq(FoePose.phase_show(), show, 0.000001)
	pose.on_event(_event(DuelEvent.Type.DRAW_DAMAGE), 6.0)
	pose.on_event(_event(DuelEvent.Type.PHASE_CHANGE), 6.0)
	assert_eq(pose.pose(0, 6.0, none), &"phase", "the roar replaces the hit")
	assert_eq(pose.frame(0, &"phase", 3, 6.0, none), 0)
	assert_eq(pose.frame(0, &"phase", 3, 6.0 + show * 0.5, none), 1)
	assert_eq(pose.frame(0, &"phase", 3, 6.0 + show * 0.9, none), 2)
	assert_eq(pose.pose(0, 6.0 + show, none), &"idle", "over when the cinematic ends")


func test_death_beats_the_roar() -> void:
	var pose: FoePose = FoePose.new(1)
	var none: Array[DuelStrike] = []
	pose.on_event(_event(DuelEvent.Type.PHASE_CHANGE), 6.0)
	pose.on_event(_event(DuelEvent.Type.FOE_DEFEATED), 6.1)
	assert_eq(pose.pose(0, 6.2, none), &"death")


func test_act1_foes_with_art_have_every_state() -> void:
	for id: StringName in [
		&"ronin",
		&"masked_duelist",
		&"ashigaru_archer",
		&"oni_brute",
		&"twin_kunoichi",
		&"akaoni_warlord",
	]:
		var art: SpriteSet = SpriteLibrary.get_set(id)
		assert_not_null(art, String(id))
		assert_eq(art.errors(), PackedStringArray(), String(id))
		for state: StringName in [&"idle", &"wind_up", &"attack", &"hit", &"death"]:
			assert_gt(art.frame_count(state), 0, "%s %s" % [id, state])
		var foe: FoeData = load("res://data/foes/%s.tres" % id)
		assert_eq(foe.art_id, id)


func test_the_boss_has_a_phase_pose() -> void:
	assert_gt(SpriteLibrary.get_set(&"akaoni_warlord").frame_count(&"phase"), 0)


func test_second_twin_is_a_palette_swap() -> void:
	var first: SpriteSet = SpriteLibrary.body_set(&"twin_kunoichi", 0)
	var second: SpriteSet = SpriteLibrary.body_set(&"twin_kunoichi", 1)
	assert_eq(first, SpriteLibrary.get_set(&"twin_kunoichi"))
	assert_not_null(second)
	assert_ne(first, second)
	assert_eq(second.errors(), PackedStringArray())
	assert_eq(second.frame_count(&"idle"), first.frame_count(&"idle"))
	assert_eq(second.frame_size(), first.frame_size())


func test_single_body_foes_share_one_set() -> void:
	assert_eq(SpriteLibrary.body_set(&"ronin", 1), SpriteLibrary.get_set(&"ronin"))
	assert_null(SpriteLibrary.body_set(&"nobody", 0))


func test_unknown_art_is_null() -> void:
	assert_null(SpriteLibrary.get_set(&"nobody"))


func test_red_mark_clears_tall_foes() -> void:
	assert_eq(FoeArt.new(&"", 1).mark_height(), FoeArt.MARK_MIN_HEIGHT)
	assert_eq(FoeArt.new(&"ronin", 1).mark_height(), FoeArt.MARK_MIN_HEIGHT)
	var boss: float = SpriteLibrary.get_set(&"akaoni_warlord").frame_size().y
	assert_eq(FoeArt.new(&"akaoni_warlord", 1).mark_height(), boss + FoeArt.MARK_CLEARANCE)


func test_twins_draw_with_their_own_sets() -> void:
	var art: FoeArt = FoeArt.new(&"twin_kunoichi", 2)
	assert_true(art.has_art())
	assert_false(FoeArt.new(&"nobody", 1).has_art())
