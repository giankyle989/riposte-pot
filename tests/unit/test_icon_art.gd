extends GutTest
## Icons (P2.33): every charm, omen and map stop has a code-made icon, all on one 15x15 canvas,
## and an icon sits a fixed gap left of the centred text it labels.


func _ids(dir: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".tres"):
			out.append((load(dir.path_join(file)) as Resource).get("id"))
	return out


func test_every_charm_and_omen_has_an_icon() -> void:
	var ids: Array[StringName] = _ids("res://data/charms")
	ids.append_array(_ids("res://data/omens"))
	assert_eq(ids.size(), 16)
	for id: StringName in ids:
		assert_true(IconArt.has(id), String(id))


func test_every_map_stop_and_the_boss_have_icons() -> void:
	for type: int in MapStop.Type.values():
		assert_true(IconArt.has(IconArt.stop_id(type)), str(type))
	assert_true(IconArt.has(IconArt.BOSS))


func test_icons_share_one_small_canvas() -> void:
	var icons: SpriteSet = SpriteLibrary.get_set(&"icons")
	assert_eq(icons.errors(), PackedStringArray())
	assert_eq(icons.frame_size(), Vector2i(IconArt.SIZE, IconArt.SIZE))


func test_unknown_ids_have_no_icon() -> void:
	assert_false(IconArt.has(&"nothing"))
	assert_null(IconArt.texture(&"nothing"))


func test_row_icon_sits_left_of_centred_text() -> void:
	var at: Vector2 = IconArt.row_position(Vector2(320.0, 100.0), 80.0)
	assert_eq(at.x, 320.0 - 40.0 - IconArt.GAP - IconArt.SIZE)
	assert_eq(at.y, 100.0 - IconArt.BASELINE_LIFT)
