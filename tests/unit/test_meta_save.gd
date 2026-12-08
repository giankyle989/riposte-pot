extends GutTest
## Meta save (P2.23, ADR 0006): versioned JSON, atomic write through a .tmp file with the last
## file kept as .bak, corrupt files renamed .corrupt (never overwritten) with a fall back to
## .bak then defaults, every value type-checked and clamped, unknown keys ignored, old versions
## migrated. Each test uses its own Meta instance and a scratch folder, never the real save.

const META_SCRIPT: GDScript = preload("res://scripts/meta.gd")
const DIR: String = "user://test_meta_save"

var _path: String = DIR + "/save.json"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + name)


func after_all() -> void:
	for name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + name)
	DirAccess.remove_absolute(DIR)


func _meta() -> Node:
	var meta: Node = META_SCRIPT.new()
	meta.save_path = _path
	autofree(meta)
	return meta


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _filled() -> Node:
	var meta: Node = _meta()
	meta.unlocked_blades.assign(["nodachi"])
	meta.unlocked_charms.assign(["perfect_edge", "wide_guard"])
	meta.unlocked_omens.assign(["coin"])
	meta.dishonor_unlocked = 3
	meta.dishonor_level = 2
	meta.tutorial_seen.assign(["strike", "parry"])
	return meta


func test_a_save_round_trips() -> void:
	assert_true(_filled().save())
	var loaded: Node = _meta()
	loaded.load_save()
	assert_eq(loaded.unlocked_blades, ["nodachi"] as Array[String])
	assert_eq(loaded.unlocked_charms, ["perfect_edge", "wide_guard"] as Array[String])
	assert_eq(loaded.unlocked_omens, ["coin"] as Array[String])
	assert_eq(loaded.dishonor_unlocked, 3)
	assert_eq(loaded.dishonor_level, 2)
	assert_eq(loaded.tutorial_seen, ["strike", "parry"] as Array[String])


func test_the_file_carries_the_version() -> void:
	_filled().save()
	var data: Dictionary = JSON.parse_string(_read(_path))
	assert_eq(int(data["version"]), META_SCRIPT.SAVE_VERSION)
	assert_eq(META_SCRIPT.SAVE_VERSION, 1)


func test_saving_keeps_the_previous_file_as_bak_and_leaves_no_tmp() -> void:
	var meta: Node = _filled()
	meta.save()
	var first: String = _read(_path)
	meta.dishonor_level = 1
	meta.save()
	assert_eq(_read(_path + ".bak"), first)
	assert_ne(_read(_path), first)
	assert_false(FileAccess.file_exists(_path + ".tmp"))


func test_a_missing_file_gives_defaults() -> void:
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.unlocked_charms.size(), 0)
	assert_eq(meta.dishonor_level, 0)
	assert_false(FileAccess.file_exists(_path), "loading never writes")


func test_a_missing_file_after_a_crash_loads_the_bak() -> void:
	# A crash between moving save.json to .bak and moving .tmp into place leaves only the .bak.
	_filled().save()
	DirAccess.rename_absolute(_path, _path + ".bak")
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.dishonor_unlocked, 3)


func test_a_corrupt_file_loads_the_bak_and_is_kept_as_corrupt() -> void:
	var meta: Node = _filled()
	meta.save()
	meta.dishonor_level = 1
	meta.save()
	_write(_path, "{ not json")
	var loaded: Node = _meta()
	loaded.load_save()
	assert_eq(loaded.dishonor_level, 2, "the .bak (the save before last)")
	assert_eq(_read(_path + ".corrupt"), "{ not json", "never silently lost")
	assert_false(FileAccess.file_exists(_path), "moved aside, not overwritten")
	assert_push_error_count(1, "a corrupt file is reported")


func test_corrupt_file_and_bak_give_defaults() -> void:
	_write(_path, "[1, 2")
	_write(_path + ".bak", "")
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.unlocked_charms.size(), 0)
	assert_eq(meta.dishonor_unlocked, 0)
	assert_true(FileAccess.file_exists(_path + ".corrupt"))
	assert_true(FileAccess.file_exists(_path + ".bak.corrupt"))
	assert_push_error_count(2)


func test_a_json_value_that_is_not_an_object_is_corrupt() -> void:
	_write(_path, "[1, 2, 3]")
	var meta: Node = _meta()
	meta.load_save()
	assert_true(FileAccess.file_exists(_path + ".corrupt"))
	assert_push_error_count(1)


func test_an_old_unversioned_file_loads() -> void:
	# The Phase 1 format: no version key.
	_write(
		_path,
		(
			'{"unlocked_blades": [], "unlocked_charms": ["gilded_cut"], "unlocked_omens": [],'
			+ ' "dishonor_unlocked": 1, "dishonor_level": 1}'
		)
	)
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.unlocked_charms, ["gilded_cut"] as Array[String])
	assert_eq(meta.dishonor_level, 1)
	assert_eq(meta.tutorial_seen.size(), 0, "no prompts seen in the old file")
	assert_false(FileAccess.file_exists(_path + ".corrupt"))


func test_values_are_type_checked_and_clamped() -> void:
	_write(
		_path,
		(
			'{"version": 1, "unlocked_charms": ["a", 5, null, "b", "a"], "unlocked_omens": "coin",'
			+ ' "dishonor_unlocked": 99, "dishonor_level": -4, "unlocked_blades": {"x": 1}}'
		)
	)
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.unlocked_charms, ["a", "b"] as Array[String], "strings only, once each")
	assert_eq(meta.unlocked_omens.size(), 0, "not a list")
	assert_eq(meta.unlocked_blades.size(), 0)
	assert_eq(meta.dishonor_unlocked, Tuning.DISHONOR_MAX)
	assert_eq(meta.dishonor_level, 0)


func test_the_level_never_exceeds_what_is_unlocked() -> void:
	_write(_path, '{"version": 1, "dishonor_unlocked": 2, "dishonor_level": 7}')
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.dishonor_level, 2)


func test_unknown_keys_are_ignored() -> void:
	_write(_path, '{"version": 1, "dishonor_unlocked": 1, "gold": 500, "future": [1]}')
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.dishonor_unlocked, 1)
	assert_false("gold" in meta)


func test_a_number_given_as_float_or_text_is_handled() -> void:
	_write(_path, '{"version": 1, "dishonor_unlocked": 2.0, "dishonor_level": "1"}')
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.dishonor_unlocked, 2, "JSON numbers arrive as floats")
	assert_eq(meta.dishonor_level, 0, "text is not a number")


func test_a_newer_version_still_loads_what_it_knows() -> void:
	_write(_path, '{"version": 99, "dishonor_unlocked": 4, "dishonor_level": 4}')
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.dishonor_unlocked, 4)
