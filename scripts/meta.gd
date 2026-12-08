extends Node
## Meta progression: unlocks and Dishonor level, saved between runs (ADR 0006).
## The save is versioned JSON. A write goes to SAVE_PATH.tmp first; the previous file is kept as
## .bak and then the .tmp is moved into place, so a crash leaves either the old file, the .bak or
## the new file. A file that does not parse is renamed .corrupt (never overwritten) and the .bak
## is tried, then defaults. Every value read is type-checked and clamped; unknown keys are
## ignored; older versions are migrated in order.

## Button prompt style (P2.25): AUTO follows the last-used device.
enum PromptStyle { AUTO, KEYBOARD, XBOX, PLAYSTATION }

const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 1
## Volume and effects settings are percentages in steps of SETTING_STEP.
const SETTING_MAX: int = 100
const SETTING_STEP: int = 10
## A volume of 0 is this many dB (silent).
const MUTE_DB: float = -80.0
const BUSES: Array[StringName] = [&"Music", &"SFX"]

## Where this instance saves; tests point it at a scratch folder.
var save_path: String = SAVE_PATH
var unlocked_blades: Array[String] = []
var unlocked_charms: Array[String] = []
var unlocked_omens: Array[String] = []
var dishonor_unlocked: int = 0
var dishonor_level: int = 0
## Tutorial prompts already shown (P2.24), by id; each shows once ever.
var tutorial_seen: Array[String] = []

# Settings (P2.25; PROJECT_CONTEXT "Settings menu" and "Comfort and accessibility").
var master_volume: int = SETTING_MAX
var music_volume: int = SETTING_MAX
var sfx_volume: int = SETTING_MAX
var fullscreen: bool = false
## One intensity for all shake and flash.
var effects_intensity: int = SETTING_MAX
## Flashes become a brief darken.
var reduce_flashes: bool = false
var slow_motion: bool = true
var prompt_style: PromptStyle = PromptStyle.AUTO


func _ready() -> void:
	load_save()
	apply_settings()


## Pushes the volume and window settings to the engine. Duel effects read their settings when a
## duel starts.
func apply_settings() -> void:
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	AudioServer.set_bus_volume_db(0, volume_db(master_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), volume_db(music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"SFX"), volume_db(sfx_volume))
	var mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


## A 0-100 volume setting in dB; 0 is silent.
static func volume_db(percent: int) -> float:
	if percent <= 0:
		return MUTE_DB
	return linear_to_db(float(percent) / SETTING_MAX)


## Writes the save atomically. False (and the old file untouched) when the write fails.
func save() -> bool:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"unlocked_blades": unlocked_blades,
		"unlocked_charms": unlocked_charms,
		"unlocked_omens": unlocked_omens,
		"dishonor_unlocked": dishonor_unlocked,
		"dishonor_level": dishonor_level,
		"tutorial_seen": tutorial_seen,
		"settings":
		{
			"master_volume": master_volume,
			"music_volume": music_volume,
			"sfx_volume": sfx_volume,
			"fullscreen": fullscreen,
			"effects_intensity": effects_intensity,
			"reduce_flashes": reduce_flashes,
			"slow_motion": slow_motion,
			"prompt_style": prompt_style,
		},
	}
	var tmp: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Meta: could not write %s (%s)" % [tmp, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(save_path):
		_replace(save_path, save_path + ".bak")
	return _replace(tmp, save_path)


## Loads the save, or the .bak, or keeps the defaults. Never writes a save.
func load_save() -> void:
	_reset()
	var data: Variant = _read(save_path)
	if data == null:
		data = _read(save_path + ".bak")
	if data is Dictionary:
		_apply(_migrate(data))


func _reset() -> void:
	unlocked_blades.clear()
	unlocked_charms.clear()
	unlocked_omens.clear()
	dishonor_unlocked = 0
	dishonor_level = 0
	tutorial_seen.clear()
	master_volume = SETTING_MAX
	music_volume = SETTING_MAX
	sfx_volume = SETTING_MAX
	fullscreen = false
	effects_intensity = SETTING_MAX
	reduce_flashes = false
	slow_motion = true
	prompt_style = PromptStyle.AUTO


## The parsed save at path, or null when it is missing or corrupt. A corrupt file is moved to
## path.corrupt first, so the next save cannot overwrite it.
func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	# A JSON instance reports a parse failure quietly (JSON.parse_string logs an engine error).
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		return json.data
	push_error("Meta: %s is not a valid save; kept as %s.corrupt" % [path, path])
	_replace(path, path + ".corrupt")
	return null


## Upgrades an older save, one version at a time. Version 0 is the unversioned Phase 1 file,
## whose keys are the same as version 1. A newer version loads the keys it knows.
func _migrate(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("version", 0)) if data.get("version") is float else 0
	if version < 1:
		data["version"] = 1
	return data


func _apply(data: Dictionary) -> void:
	unlocked_blades.assign(_ids(data.get("unlocked_blades")))
	unlocked_charms.assign(_ids(data.get("unlocked_charms")))
	unlocked_omens.assign(_ids(data.get("unlocked_omens")))
	dishonor_unlocked = clampi(_int(data.get("dishonor_unlocked")), 0, Tuning.DISHONOR_MAX)
	dishonor_level = clampi(_int(data.get("dishonor_level")), 0, dishonor_unlocked)
	tutorial_seen.assign(_ids(data.get("tutorial_seen")))
	var settings: Variant = data.get("settings")
	if settings is Dictionary:
		_apply_settings_data(settings)


## Each setting is kept only when it has the right type; numbers are clamped and snapped.
func _apply_settings_data(settings: Dictionary) -> void:
	master_volume = _percent(settings.get("master_volume"), master_volume)
	music_volume = _percent(settings.get("music_volume"), music_volume)
	sfx_volume = _percent(settings.get("sfx_volume"), sfx_volume)
	effects_intensity = _percent(settings.get("effects_intensity"), effects_intensity)
	fullscreen = _bool(settings.get("fullscreen"), fullscreen)
	reduce_flashes = _bool(settings.get("reduce_flashes"), reduce_flashes)
	slow_motion = _bool(settings.get("slow_motion"), slow_motion)
	var style: Variant = settings.get("prompt_style")
	if (style is float or style is int) and int(style) >= 0 and int(style) < PromptStyle.size():
		prompt_style = int(style) as PromptStyle


## A 0-100 setting snapped to SETTING_STEP; fallback when not a number.
func _percent(value: Variant, fallback: int) -> int:
	if not (value is float or value is int):
		return fallback
	var snapped: int = roundi(float(value) / SETTING_STEP) * SETTING_STEP
	return clampi(snapped, 0, SETTING_MAX)


func _bool(value: Variant, fallback: bool) -> bool:
	return value if value is bool else fallback


## The strings in a list, each once; anything else gives an empty list.
func _ids(value: Variant) -> Array[String]:
	var ids: Array[String] = []
	if value is Array:
		for item: Variant in value:
			if item is String and not ids.has(item):
				ids.append(item)
	return ids


## A JSON number as an int (JSON numbers parse as floats); anything else is 0.
func _int(value: Variant) -> int:
	if value is float or value is int:
		return int(value)
	return 0


## Moves from over to, replacing to if it exists.
func _replace(from: String, to: String) -> bool:
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	var error: Error = DirAccess.rename_absolute(from, to)
	if error != OK:
		push_error("Meta: could not move %s to %s (%s)" % [from, to, error_string(error)])
	return error == OK
