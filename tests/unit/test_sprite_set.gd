extends GutTest
## Sprite sets (P2.27, ADR 0007): every frame of a set shares one odd-width canvas so the feet
## pixel (bottom centre) sits on the ground line; foes face left by a mirrored draw rect.
## The act 1 palette keeps the color reservation, and every library set is valid.

const PALETTE: Dictionary = {"a": Color("102030"), "b": Color("c0d0e0")}
const STATES: Dictionary = {
	"idle": [[".a.", "aba"], [".b.", "aba"]],
	"hit": [["b.b", "aba"]],
}


func test_set_bakes_every_frame() -> void:
	var sprite_set: SpriteSet = SpriteSet.new(STATES, PALETTE)
	assert_eq(sprite_set.errors().size(), 0)
	assert_eq(sprite_set.frame_count(&"idle"), 2)
	assert_eq(sprite_set.frame_count(&"hit"), 1)
	assert_eq(sprite_set.frame_count(&"death"), 0)
	assert_eq(sprite_set.frame_size(), Vector2i(3, 2))
	assert_eq(sprite_set.texture(&"idle", 1).get_size(), Vector2(3, 2))
	assert_null(sprite_set.texture(&"death", 0))


func test_feet_anchor_is_bottom_centre() -> void:
	assert_eq(SpriteSet.new(STATES, PALETTE).anchor(), Vector2i(1, 1))


func test_mixed_frame_sizes_are_an_error() -> void:
	var states: Dictionary = {"idle": [["a.a", "aaa"], ["a.a"]]}
	assert_eq(SpriteSet.new(states, PALETTE).errors().size(), 1)


func test_even_width_is_an_error() -> void:
	var states: Dictionary = {"idle": [["ab", "ba"]]}
	assert_eq(SpriteSet.new(states, PALETTE).errors().size(), 1)


func test_bad_frame_errors_name_the_state() -> void:
	var states: Dictionary = {"hit": [["a?a"]]}
	var errors: PackedStringArray = SpriteSet.new(states, PALETTE).errors()
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "hit")


func test_palette_swap_changes_pixels_not_shape() -> void:
	var swapped: Dictionary = {"a": Color("405060"), "b": Color("c0d0e0")}
	var sprite_set: SpriteSet = SpriteSet.new(STATES, swapped)
	var img: Image = sprite_set.texture(&"idle", 0).get_image()
	assert_eq(img.get_pixel(1, 0), Color("405060"))
	assert_eq(sprite_set.frame_size(), Vector2i(3, 2))


func test_draw_rect_puts_feet_on_the_ground_point() -> void:
	var sprite_set: SpriteSet = SpriteSet.new(STATES, PALETTE)
	assert_eq(sprite_set.draw_rect(Vector2(100, 200), 3, false), Rect2(97, 194, 9, 6))


func test_mirrored_draw_rect_keeps_the_feet_column() -> void:
	var sprite_set: SpriteSet = SpriteSet.new(STATES, PALETTE)
	assert_eq(sprite_set.draw_rect(Vector2(100, 200), 3, true), Rect2(97, 194, -9, 6))


func test_reserved_colors_are_flagged() -> void:
	assert_ne(Act1Palette.reserved_reason(Act1Palette.TELL_RED), "")
	assert_ne(Act1Palette.reserved_reason(Act1Palette.KILL_GOLD), "")
	assert_ne(Act1Palette.reserved_reason(Color("9b5de5")), "")
	assert_eq(Act1Palette.reserved_reason(Color("3d5a80")), "")


func test_act1_palette_avoids_reserved_colors() -> void:
	for key: String in Act1Palette.COLORS:
		var color: Color = Act1Palette.COLORS[key]
		assert_eq(key.length(), 1, "key %s is one character" % key)
		assert_eq(Act1Palette.reserved_reason(color), "", "palette key %s" % key)
	assert_false(Act1Palette.COLORS.has("."), "'.' is transparent")


func test_palette_swap_recolors_only_the_mapped_keys() -> void:
	var swapped: Dictionary = Act1Palette.swap({"b": "n", "B": "N"})
	assert_eq(swapped["b"], Act1Palette.COLORS["n"])
	assert_eq(swapped["B"], Act1Palette.COLORS["N"])
	assert_eq(swapped["s"], Act1Palette.COLORS["s"])
	assert_eq(swapped.size(), Act1Palette.COLORS.size())
	assert_eq(Act1Palette.COLORS["b"], Color("3d5a80"), "the shared palette is untouched")


func test_every_library_set_is_valid() -> void:
	var sets: Dictionary = SpriteLibrary.all()
	assert_gt(sets.size(), 0)
	for name: StringName in sets:
		var sprite_set: SpriteSet = sets[name]
		assert_eq(sprite_set.errors(), PackedStringArray(), String(name))


func test_oni_skin_is_deep_oxblood_outside_the_tell_red_band() -> void:
	# P2.35b: owner decision 2026-12-11. Both oni read as red, but dark enough that only a
	# tell is ever bright red.
	for key: String in ["x", "X"]:
		var skin: Color = Act1Palette.COLORS[key]
		var hue: float = skin.h * 360.0
		assert_true(hue < 20.0 or hue > 340.0, "oni skin %s is a red hue" % key)
		assert_lt(skin.v, Act1Palette.RED_FLOOR, "oni skin %s stays dark" % key)
		assert_eq(Act1Palette.reserved_reason(skin), "", "oni skin %s" % key)
	var oni: String = "".join(_rows(OniBruteSprite.STATES))
	var warlord: String = "".join(_rows(AkaoniWarlordSprite.STATES))
	assert_true(
		oni.contains("x") and not oni.contains("q"), "the Oni Brute wears oxblood, not teal"
	)
	assert_true(
		warlord.contains("x") and not warlord.contains("R"), "the warlord's skin is oxblood"
	)


func _rows(states: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for state: String in states:
		for frame: Array in states[state]:
			for row: String in frame:
				out.append(row)
	return out
