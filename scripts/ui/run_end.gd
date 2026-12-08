class_name RunEndScreen
extends Control
## Run end (P2.6): the result and the run's stats from RunState. A new run starts on parry or
## accept, but only after RESTART_DELAY of real time and once the button has been let go, so a
## press held or mashed from the duel cannot skip the screen.

signal restart

const BACK: Color = Color("140d1f")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("d8cde6")
const TITLE_SIZE: int = 24
const BODY_SIZE: int = 14
const TABLE_WIDTH: int = 300
const ROW_GAP: int = 4
const CHARM_LINES: int = 3
## Seconds of real time, not duel or Engine.time_scale time.
const RESTART_DELAY: float = 0.8
const MSEC: float = 1000.0
const ACTIONS: Array[StringName] = [&"parry", &"ui_accept"]

var won: bool = false
var slain_by: String = ""
var abandoned: bool = false

var _elapsed: float = 0.0
var _released: bool = false
var _done: bool = false
var _last_ticks: int = 0
var _prompt: Label = null


## abandoned: the player quit the run from the pause menu (P2.26).
func setup(run_won: bool, foe_name: String, run_abandoned: bool = false) -> void:
	won = run_won
	slain_by = foe_name
	abandoned = run_abandoned


func title() -> String:
	if won:
		return "Act %d cleared" % RunState.act
	return "Run abandoned" if abandoned else "Defeated"


func subtitle() -> String:
	return "" if won or slain_by.is_empty() else "Slain by %s" % slain_by


## Label and value pairs, in display order.
func rows() -> Array[PackedStringArray]:
	var columns: int = 0
	if RunState.act_map != null:
		# The boss, once the act has one, is the stop after the last column.
		columns = RunState.act_map.columns.size() + (1 if RunState.act_map.boss != null else 0)
	var reached: int = mini(RunState.map_column + 1, columns)
	var draw: String = (
		NumberFormat.short(RunState.biggest_draw) if RunState.biggest_draw > 0.0 else "none"
	)
	var names: PackedStringArray = []
	for charm: CharmData in RunState.charms.items:
		names.append(charm.display_name)
	var result: Array[PackedStringArray] = [
		PackedStringArray(["Foes defeated", str(RunState.foes_defeated)]),
		PackedStringArray(
			["Furthest stop", "Act %d, stop %d of %d" % [RunState.act, reached, columns]]
		),
		PackedStringArray(["Biggest draw", draw]),
		PackedStringArray(
			["Blade", RunState.blade.display_name if RunState.blade != null else "none"]
		),
		PackedStringArray(["Charms", ", ".join(names) if not names.is_empty() else "none"]),
	]
	return result


func prompt_shown() -> bool:
	return _elapsed >= RESTART_DELAY


## One input step: seconds of real time since the last step, and the restart buttons' state.
func read_input(seconds: float, just_pressed: bool, held: bool) -> void:
	if _done:
		return
	_elapsed += seconds
	if _prompt != null:
		_prompt.visible = prompt_shown()
	if not held:
		_released = true
		return
	if just_pressed and _released and prompt_shown():
		_done = true
		set_process(false)
		restart.emit()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back: ColorRect = ColorRect.new()
	back.color = BACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size.x = TABLE_WIDTH
	box.add_theme_constant_override("separation", ROW_GAP)
	center.add_child(box)
	box.add_child(_label(title(), TEXT, TITLE_SIZE, HORIZONTAL_ALIGNMENT_CENTER))
	if not subtitle().is_empty():
		box.add_child(_label(subtitle(), DIM_TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("", TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_CENTER))
	var table: GridContainer = GridContainer.new()
	table.columns = 2
	box.add_child(table)
	var all: Array[PackedStringArray] = rows()
	for row: PackedStringArray in all.slice(0, all.size() - 1):
		var name_label: Label = _label(row[0], DIM_TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(name_label)
		table.add_child(_label(row[1], TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_RIGHT))
	# Charms get a full-width row that wraps: five names do not fit beside a label.
	var charms: PackedStringArray = all[all.size() - 1]
	box.add_child(_label(charms[0], DIM_TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_LEFT))
	var charm_list: Label = _label(charms[1], TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	charm_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	charm_list.max_lines_visible = CHARM_LINES
	box.add_child(charm_list)
	box.add_child(_label("", TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_CENTER))
	_prompt = _label("Press parry for a new run", DIM_TEXT, BODY_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.visible = false
	box.add_child(_prompt)
	_last_ticks = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var seconds: float = (now - _last_ticks) / MSEC
	_last_ticks = now
	var just_pressed: bool = false
	var held: bool = false
	for action: StringName in ACTIONS:
		just_pressed = just_pressed or Input.is_action_just_pressed(action)
		held = held or Input.is_action_pressed(action)
	read_input(seconds, just_pressed, held)


func _label(text: String, color: Color, size: int, align: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	return label
