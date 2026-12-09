extends GutTest
## Color reservation (P2.32, ADR 0008): red is only for unparryable tells, purple only for
## grabs, gold only for the kill line. No color literal outside the palette falls in a reserved
## band; Ki is cream and turns gold only once the kill line is reached.

const PALETTE_FILE: String = "res://scripts/art/act1_palette.gd"
const HEX: String = 'Color\\(\\s*"#?([0-9a-fA-F]{6})'
const FLOATS: String = "Color\\(\\s*([0-9.]+),\\s*([0-9.]+),\\s*([0-9.]+)"


func test_ki_is_cream_until_the_kill_line() -> void:
	assert_eq(Act1Palette.ki_color(true), Act1Palette.KILL_GOLD)
	assert_eq(Act1Palette.reserved_reason(Act1Palette.ki_color(false)), "")
	assert_eq(Act1Palette.reserved_reason(Act1Palette.KI_CREAM), "")


func test_no_color_literal_is_reserved() -> void:
	var hex: RegEx = RegEx.create_from_string(HEX)
	var floats: RegEx = RegEx.create_from_string(FLOATS)
	var files: PackedStringArray = _scripts("res://scripts")
	assert_gt(files.size(), 10)
	for path: String in files:
		if path == PALETTE_FILE or path.contains("/sprites/"):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		for m: RegExMatch in hex.search_all(text):
			var c: Color = Color(m.get_string(1))
			assert_eq(Act1Palette.reserved_reason(c), "", "%s #%s" % [path, m.get_string(1)])
		for m: RegExMatch in floats.search_all(text):
			var c: Color = Color(
				m.get_string(1).to_float(), m.get_string(2).to_float(), m.get_string(3).to_float()
			)
			assert_eq(Act1Palette.reserved_reason(c), "", "%s %s" % [path, m.get_string()])


func _scripts(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(sub)))
	return out
