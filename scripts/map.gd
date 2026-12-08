class_name MapScreen
extends Control
## Placeholder map until the map generator (P2.4) and map screen (P2.5): shows where the run is
## and starts the next stop on a parry press.

signal stop_chosen

const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("d8cde6")
const TITLE_SIZE: int = 24
const BODY_SIZE: int = 14

var _act: int = 1
var _columns: int = 1
## False on the first frame, so the press that opened this screen does not also choose a stop.
var _input_ready: bool = false


func setup(act: int, columns: int) -> void:
	_act = act
	_columns = columns


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back: ColorRect = ColorRect.new()
	back.color = BACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	box.add_child(
		_label(
			"Act %d - stop %d of %d" % [_act, RunState.map_column + 1, _columns], TEXT, TITLE_SIZE
		)
	)
	box.add_child(
		_label(
			"HP %d / %d    Gold %d" % [RunState.hp, RunState.max_hp, RunState.gold],
			DIM_TEXT,
			BODY_SIZE
		)
	)
	box.add_child(_label("Press parry to fight", DIM_TEXT, BODY_SIZE))


func _process(_delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		return
	if Input.is_action_just_pressed("parry"):
		set_process(false)
		stop_chosen.emit()


func _label(text: String, color: Color, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	return label
