extends GutTest
## Act 1 dusk backdrop (P2.31): baked once, covers the view plus the shake margin, keeps the
## strike lane dark enough for the red tell, uses no reserved color, and its petals (timed
## from the duel clock) never drift into the strike lane.

var _image: Image = DuskBackdrop.bake()


func test_covers_the_view_and_the_shake_margin() -> void:
	var margin: int = int(DuelView.WORLD_MARGIN)
	assert_eq(_image.get_size(), DuskBackdrop.VIEW + Vector2i(2 * margin, 2 * margin))
	assert_eq(DuskBackdrop.ORIGIN, Vector2(-margin, -margin))


func test_strike_lane_keeps_red_tell_contrast() -> void:
	var lane: Rect2i = DuskBackdrop.STRIKE_LANE
	var worst: float = INF
	for y: int in range(lane.position.y, lane.end.y):
		for x: int in range(lane.position.x, lane.end.x):
			var c: Color = _image.get_pixel(
				x - int(DuskBackdrop.ORIGIN.x), y - int(DuskBackdrop.ORIGIN.y)
			)
			worst = minf(worst, Act1Palette.contrast(Act1Palette.TELL_RED, c))
	assert_gte(worst, DuskBackdrop.MIN_TELL_CONTRAST)


func test_no_reserved_color_in_the_backdrop() -> void:
	var seen: Dictionary = {}
	for y: int in range(0, _image.get_height(), 2):
		for x: int in range(0, _image.get_width()):
			seen[_image.get_pixel(x, y).to_html()] = true
	for html: String in seen:
		assert_eq(Act1Palette.reserved_reason(Color(html)), "", html)


func test_petals_never_enter_the_strike_lane() -> void:
	var lane: Rect2 = Rect2(DuskBackdrop.STRIKE_LANE)
	for i: int in DuskBackdrop.PETALS:
		var t: float = 0.0
		while t < 120.0:
			assert_false(lane.has_point(DuskBackdrop.petal(i, t)), "petal %d at %.1f" % [i, t])
			t += 0.25


func test_petals_follow_the_clock() -> void:
	assert_eq(DuskBackdrop.petal(3, 7.5), DuskBackdrop.petal(3, 7.5))
	assert_ne(DuskBackdrop.petal(3, 7.5), DuskBackdrop.petal(3, 8.0))


func test_contrast_ratio() -> void:
	assert_almost_eq(Act1Palette.contrast(Color.WHITE, Color.BLACK), 21.0, 0.01)
	assert_almost_eq(Act1Palette.contrast(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_almost_eq(Act1Palette.contrast(Color("777777"), Color("777777")), 1.0, 0.001)
