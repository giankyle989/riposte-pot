class_name RunEndScreen
extends Control
## Placeholder run end until the end screen (P2.6): shows the result and run stats, and starts
## a new run on a parry press.

signal restart

const BACK: Color = Color("140d1f")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("d8cde6")
const TITLE_SIZE: int = 24
const BODY_SIZE: int = 14

var won: bool = false
## False on the first frame, so the press that ended the duel does not also restart.
var _input_ready: bool = false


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
	box.add_child(_label("Act cleared" if won else "Run over", TEXT, TITLE_SIZE))
	var stats: String = (
		"Foes defeated %d    Biggest draw %s"
		% [RunState.foes_defeated, NumberFormat.short(RunState.biggest_draw)]
	)
	box.add_child(_label(stats, DIM_TEXT, BODY_SIZE))
	box.add_child(_label("Press parry for a new run", DIM_TEXT, BODY_SIZE))


func _process(_delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		return
	if Input.is_action_just_pressed("parry"):
		set_process(false)
		restart.emit()


func _label(text: String, color: Color, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	return label
