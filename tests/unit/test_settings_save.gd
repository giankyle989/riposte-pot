extends GutTest
## Settings in the Meta save (P2.25): defaults, round trip, clamping, and old files without
## settings. Uses its own Meta instance and a scratch folder, never the real save.

const META_SCRIPT: GDScript = preload("res://scripts/meta.gd")
const DIR: String = "user://test_settings_save"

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


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _assert_defaults(meta: Node) -> void:
	assert_eq(meta.master_volume, 100)
	assert_eq(meta.music_volume, 100)
	assert_eq(meta.sfx_volume, 100)
	assert_false(meta.fullscreen)
	assert_eq(meta.effects_intensity, 100)
	assert_false(meta.reduce_flashes)
	assert_true(meta.slow_motion)
	assert_eq(meta.prompt_style, META_SCRIPT.PromptStyle.AUTO)


func test_defaults() -> void:
	var meta: Node = _meta()
	meta.load_save()
	_assert_defaults(meta)


func test_settings_round_trip() -> void:
	var meta: Node = _meta()
	meta.master_volume = 70
	meta.music_volume = 0
	meta.sfx_volume = 40
	meta.fullscreen = true
	meta.effects_intensity = 30
	meta.reduce_flashes = true
	meta.slow_motion = false
	meta.prompt_style = META_SCRIPT.PromptStyle.PLAYSTATION
	meta.save()
	var loaded: Node = _meta()
	loaded.load_save()
	assert_eq(loaded.master_volume, 70)
	assert_eq(loaded.music_volume, 0)
	assert_eq(loaded.sfx_volume, 40)
	assert_true(loaded.fullscreen)
	assert_eq(loaded.effects_intensity, 30)
	assert_true(loaded.reduce_flashes)
	assert_false(loaded.slow_motion)
	assert_eq(loaded.prompt_style, META_SCRIPT.PromptStyle.PLAYSTATION)


func test_an_old_file_without_settings_gets_defaults() -> void:
	_write('{"version": 1, "dishonor_unlocked": 1}')
	var meta: Node = _meta()
	meta.load_save()
	_assert_defaults(meta)


func test_settings_are_clamped_and_type_checked() -> void:
	_write(
		(
			'{"version": 1, "settings": {"master_volume": 250, "music_volume": -5,'
			+ ' "sfx_volume": "loud", "fullscreen": 1, "effects_intensity": 33,'
			+ ' "reduce_flashes": "yes", "slow_motion": false, "prompt_style": 9}}'
		)
	)
	var meta: Node = _meta()
	meta.load_save()
	assert_eq(meta.master_volume, 100)
	assert_eq(meta.music_volume, 0)
	assert_eq(meta.sfx_volume, 100, "not a number: default")
	assert_false(meta.fullscreen, "not a bool: default")
	assert_eq(meta.effects_intensity, 30, "snapped to the 10 step")
	assert_false(meta.reduce_flashes)
	assert_false(meta.slow_motion)
	assert_eq(meta.prompt_style, META_SCRIPT.PromptStyle.AUTO)


func test_settings_that_are_not_an_object_give_defaults() -> void:
	_write('{"version": 1, "settings": [1, 2]}')
	var meta: Node = _meta()
	meta.load_save()
	_assert_defaults(meta)


func test_volume_to_decibels() -> void:
	assert_eq(META_SCRIPT.volume_db(100), 0.0)
	assert_almost_eq(META_SCRIPT.volume_db(50), linear_to_db(0.5), 0.0001)
	assert_eq(META_SCRIPT.volume_db(0), -80.0, "0 mutes")
