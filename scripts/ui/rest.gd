class_name RestScreen
extends Control
## Rest (P2.20): heal Tuning.REST_HEAL HP or remove one held charm, then back to the map; Leave
## takes neither. The screen only reports the choice; MainFlow applies it through RunState.
## HP and charms are read from RunState. Placeholder text until the UI art.

## Three outcomes: heal (true, -1); remove the charm in slot remove_index (false, index >= 0);
## leave (false, -1).
signal finished(heal: bool, remove_index: int)

const FULL_HP: String = "HP is full"
const NO_CHARMS: String = "No charms to remove"
const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("b9aec9")
const ACCENT: Color = Color("a8d672")
const OUTLINE: Color = Color("0d0812")
const TITLE_SIZE: int = 18
const BODY_SIZE: int = 12
const OUTLINE_SIZE: int = 4
const TITLE_Y: float = 48.0
const STATUS_Y: float = 72.0
const ROWS_Y: float = 120.0
const ROW_GAP: float = 26.0
const DESCRIPTION_Y: float = 290.0
const MESSAGE_Y: float = 310.0
const HINT_Y: float = 334.0
const CURSOR_GAP: float = 16.0
const HEAL_ROW: int = 0
const REMOVE_ROW: int = 1

## True while choosing which charm to remove.
var removing: bool = false
## The last refusal ("HP is full", "No charms to remove"), cleared by the next move.
var message: String = ""

var _cursor: int = 0
var _done: bool = false
## False on the first frame, so the press that opened this screen does not also choose.
var _input_ready: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The selectable rows, top to bottom.
func rows() -> PackedStringArray:
	var result: PackedStringArray = []
	if removing:
		for charm: CharmData in RunState.charms.items:
			result.append("Remove %s" % charm.display_name)
		result.append("Back")
		return result
	return PackedStringArray(["Heal %d HP" % Tuning.REST_HEAL, "Remove a charm", "Leave"])


func move_selection(step: int) -> void:
	_cursor = clampi(_cursor + step, 0, rows().size() - 1)
	message = ""
	queue_redraw()


func confirm() -> void:
	if _done:
		return
	var last: int = rows().size() - 1
	if removing:
		if _cursor == last:
			back()
		else:
			_finish(false, _cursor)
		return
	match _cursor:
		HEAL_ROW:
			if RunState.hp >= RunState.max_hp:
				message = FULL_HP
			else:
				_finish(true, -1)
		REMOVE_ROW:
			if RunState.charms.items.is_empty():
				message = NO_CHARMS
			else:
				removing = true
				_cursor = 0
		_:
			_finish(false, -1)
	queue_redraw()


## Cancel: from the charm list back to the choices; from the choices, leave.
func back() -> void:
	if _done:
		return
	if removing:
		removing = false
		_cursor = REMOVE_ROW
		queue_redraw()
	else:
		_finish(false, -1)


func _finish(heal: bool, remove_index: int) -> void:
	_done = true
	set_process(false)
	finished.emit(heal, remove_index)


func _process(_delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		return
	if Input.is_action_just_pressed("ui_up"):
		move_selection(-1)
	elif Input.is_action_just_pressed("ui_down"):
		move_selection(1)
	elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("parry"):
		confirm()
	elif Input.is_action_just_pressed("ui_cancel"):
		back()


# --- Drawing ---


func _description() -> String:
	if removing:
		var held: Array[CharmData] = RunState.charms.items
		return held[_cursor].description if _cursor < held.size() else ""
	match _cursor:
		HEAL_ROW:
			return "Restore %d HP, up to your max." % Tuning.REST_HEAL
		REMOVE_ROW:
			return "Free a charm slot."
	return ""


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var mid: float = size.x / 2.0
	var title: String = "Rest: remove which charm?" if removing else "Rest"
	_text(title, Vector2(mid, TITLE_Y), ACCENT, TITLE_SIZE)
	var status: String = (
		"HP %d / %d    Charms %d / %d"
		% [RunState.hp, RunState.max_hp, RunState.charms.items.size(), Tuning.CHARM_SLOTS]
	)
	_text(status, Vector2(mid, STATUS_Y), DIM_TEXT, BODY_SIZE)
	var labels: PackedStringArray = rows()
	for i: int in labels.size():
		var at: Vector2 = Vector2(mid, ROWS_Y + i * ROW_GAP)
		var selected: bool = i == _cursor
		var width: float = _width(labels[i], BODY_SIZE)
		var alpha: float = 1.0 if selected else IconArt.DIM_ALPHA
		var icon: float = IconArt.draw_row(self, row_icon(i), at, width, alpha)
		_text(labels[i], at, TEXT if selected else DIM_TEXT, BODY_SIZE)
		if selected:
			_text(">", at - Vector2(width / 2.0 + icon + CURSOR_GAP, 0.0), TEXT, BODY_SIZE)
	_text(_description(), Vector2(mid, DESCRIPTION_Y), TEXT, BODY_SIZE)
	_text(message, Vector2(mid, MESSAGE_Y), ACCENT, BODY_SIZE)
	var hint: String = (
		"Up / Down to choose, Accept to pick, Cancel to %s" % ("go back" if removing else "leave")
	)
	_text(hint, Vector2(mid, HINT_Y), DIM_TEXT, BODY_SIZE)


## The icon id for a row: a held charm's id while removing, else &"" (P2.33).
func row_icon(row: int) -> StringName:
	var charms: Array[CharmData] = RunState.charms.items
	return charms[row].id if removing and row < charms.size() else &""


func _width(text: String, font_size: int) -> float:
	var font: Font = ThemeDB.fallback_font
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _text(text: String, pos: Vector2, color: Color, font_size: int) -> void:
	if text == "":
		return
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(pos.x - _width(text, font_size) / 2.0, pos.y)
	draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, OUTLINE_SIZE, OUTLINE
	)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
