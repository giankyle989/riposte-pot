extends GutTest
## Strike art (P2.32): each tell starts once, at impact - lead on the duel clock, so its sound
## plays once; normal and red strikes differ by shape, not only by color.


func _strike(id: int, impact: float, lead: float, red: bool = false) -> DuelStrike:
	return DuelStrike.new(id, impact, lead, red, 10.0)


func test_a_tell_starts_once_at_impact_minus_lead() -> void:
	var art: StrikeArt = StrikeArt.new()
	var strikes: Array[DuelStrike] = [_strike(1, 2.0, 0.9)]
	assert_eq(art.started(strikes, 1.0).size(), 0, "before the tell")
	assert_eq(art.started(strikes, 1.1), strikes, "the tell starts at 1.1")
	assert_eq(art.started(strikes, 1.2).size(), 0, "only once")
	assert_eq(art.started(strikes, 1.2).size(), 0, "a paused clock starts nothing")


func test_strikes_of_one_phrase_start_in_order() -> void:
	var art: StrikeArt = StrikeArt.new()
	var first: DuelStrike = _strike(1, 2.0, 1.0)
	var second: DuelStrike = _strike(2, 2.2, 1.0, true)
	var strikes: Array[DuelStrike] = [first, second]
	assert_eq(art.started(strikes, 1.05), [first])
	assert_eq(art.started(strikes, 1.25), [second])


func test_a_long_frame_starts_every_tell_it_passed() -> void:
	var art: StrikeArt = StrikeArt.new()
	var strikes: Array[DuelStrike] = [_strike(1, 2.0, 1.0), _strike(2, 2.2, 1.0)]
	assert_eq(art.started(strikes, 1.5).size(), 2)


func test_resolved_strikes_start_nothing() -> void:
	var art: StrikeArt = StrikeArt.new()
	var strike: DuelStrike = _strike(1, 2.0, 1.0)
	strike.resolved = true
	var strikes: Array[DuelStrike] = [strike]
	assert_eq(art.started(strikes, 1.5).size(), 0)


func test_red_and_normal_differ_by_shape() -> void:
	var normal: PackedVector2Array = StrikeArt.shape(false, Vector2.ZERO)
	var red: PackedVector2Array = StrikeArt.shape(true, Vector2.ZERO)
	assert_ne(normal.size(), red.size(), "different outlines")
	var normal_box: Rect2 = _bounds(normal)
	var red_box: Rect2 = _bounds(red)
	assert_gt(normal_box.size.x / normal_box.size.y, 3.0, "normal is a slim streak")
	assert_lt(red_box.size.x / red_box.size.y, 1.6, "red is a fat head")


func _bounds(points: PackedVector2Array) -> Rect2:
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		box = box.expand(p)
	return box
