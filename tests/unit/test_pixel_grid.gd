extends GutTest
## Sprite format (P2.27, ADR 0007): a frame is rows of palette characters, '.' is transparent.
## Baking gives exact pixel colors; validation names every malformed frame.

const PALETTE: Dictionary = {"a": Color("102030"), "b": Color("c0d0e0")}


func test_bake_sets_exact_pixels() -> void:
	var img: Image = PixelGrid.bake(["ab.", ".ba"], PALETTE)
	assert_eq(img.get_width(), 3)
	assert_eq(img.get_height(), 2)
	assert_eq(img.get_format(), Image.FORMAT_RGBA8)
	assert_eq(img.get_pixel(0, 0), Color("102030"))
	assert_eq(img.get_pixel(1, 0), Color("c0d0e0"))
	assert_eq(img.get_pixel(2, 1), Color("102030"))


func test_dot_is_transparent() -> void:
	var img: Image = PixelGrid.bake(["ab.", ".ba"], PALETTE)
	assert_eq(img.get_pixel(2, 0).a, 0.0)
	assert_eq(img.get_pixel(0, 1).a, 0.0)


func test_bake_has_no_mipmaps() -> void:
	assert_false(PixelGrid.bake(["a"], PALETTE).has_mipmaps())


func test_valid_frame_has_no_errors() -> void:
	assert_eq(PixelGrid.validate(["ab.", ".ba"], PALETTE).size(), 0)


func test_empty_frame_is_an_error() -> void:
	assert_eq(PixelGrid.validate([], PALETTE).size(), 1)
	assert_eq(PixelGrid.validate([""], PALETTE).size(), 1)


func test_ragged_rows_are_an_error() -> void:
	var errors: PackedStringArray = PixelGrid.validate(["ab", "a"], PALETTE)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "row 1")


func test_unknown_character_is_an_error() -> void:
	var errors: PackedStringArray = PixelGrid.validate(["az"], PALETTE)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "'z'")


func test_texture_matches_frame_size() -> void:
	var tex: ImageTexture = PixelGrid.texture(["ab.", ".ba"], PALETTE)
	assert_eq(tex.get_size(), Vector2(3, 2))
