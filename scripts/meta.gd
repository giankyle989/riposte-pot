extends Node
## Meta progression: unlocks and Dishonor level, saved between runs.

const SAVE_PATH: String = "user://save.json"

var unlocked_blades: Array[String] = []
var unlocked_charms: Array[String] = []
var unlocked_omens: Array[String] = []
var dishonor_unlocked: int = 0
var dishonor_level: int = 0


func _ready() -> void:
	load_save()


func save() -> void:
	var data: Dictionary = {
		"unlocked_blades": unlocked_blades,
		"unlocked_charms": unlocked_charms,
		"unlocked_omens": unlocked_omens,
		"dishonor_unlocked": dishonor_unlocked,
		"dishonor_level": dishonor_level,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Meta: could not write %s (%s)" % [SAVE_PATH, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify(data, "\t"))


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var text: String = FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("Meta: %s is not a valid save, ignoring it" % SAVE_PATH)
		return
	var data: Dictionary = parsed
	unlocked_blades.assign(data.get("unlocked_blades", []))
	unlocked_charms.assign(data.get("unlocked_charms", []))
	unlocked_omens.assign(data.get("unlocked_omens", []))
	dishonor_unlocked = int(data.get("dishonor_unlocked", 0))
	dishonor_level = int(data.get("dishonor_level", 0))
