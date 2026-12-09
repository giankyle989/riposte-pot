class_name ShrineScreen
extends Control
## Shrine (P2.18): choose 1 of the offered charms or skip. With every slot full, choosing a charm
## asks which held charm it replaces (or Back). The offer comes from the caller (MainFlow; the
## elite reward reuses this screen), and the screen only reports the choice: MainFlow applies it
## to CharmSlots, which enforces the rules. Placeholder text until the UI art.

## Three outcomes: skipped (null, -1); added to a free slot (charm, -1); replaces the held charm
## in slot replace_index (charm, index >= 0).
signal finished(charm: CharmData, replace_index: int)

const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("b9aec9")
const ACCENT: Color = Color("7fd1b9")
const OUTLINE: Color = Color("0d0812")
const TITLE_SIZE: int = 18
const BODY_SIZE: int = 12
const OUTLINE_SIZE: int = 4
const TITLE_Y: float = 48.0
const SUBTITLE_Y: float = 72.0
const ROWS_Y: float = 120.0
const ROW_GAP: float = 26.0
const DESCRIPTION_Y: float = 300.0
const HINT_Y: float = 330.0
const CURSOR_GAP: float = 16.0

## The charms on offer, in draw order.
var offer: Array[CharmData] = []
## The heading over the offer ("Shrine: choose a charm", "Elite reward: choose a charm").
var title: String = ""
## True while choosing which held charm the picked one replaces.
var replacing: bool = false

var _held: CharmSlots = null
var _cursor: int = 0
var _picked: int = 0
var _done: bool = false
## False on the first frame, so the press that opened this screen does not also choose.
var _input_ready: bool = false


## Call before add_child. `held` is read only, to show the slots and know when they are full.
func setup(
	offered: Array[CharmData], held: CharmSlots, screen_title: String = "Shrine: choose a charm"
) -> void:
	offer = offered.duplicate()
	_held = held
	title = screen_title


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The selectable rows, top to bottom; the last is always Skip (or Back while replacing).
func rows() -> PackedStringArray:
	var result: PackedStringArray = []
	if replacing:
		for charm: CharmData in _held.items:
			result.append("Replace %s" % charm.display_name)
		result.append("Back")
	else:
		for charm: CharmData in offer:
			result.append(charm.display_name)
		result.append("Skip")
	return result


func move_selection(step: int) -> void:
	_cursor = clampi(_cursor + step, 0, rows().size() - 1)
	queue_redraw()


func confirm() -> void:
	if _done:
		return
	var last: int = rows().size() - 1
	if replacing:
		if _cursor == last:
			back()
		else:
			_finish(offer[_picked], _cursor)
	elif _cursor == last:
		_finish(null, -1)
	elif _held.is_full():
		_picked = _cursor
		replacing = true
		_cursor = 0
		queue_redraw()
	else:
		_finish(offer[_cursor], -1)


## Cancel: from the replace list back to the offer; from the offer, skip.
func back() -> void:
	if _done:
		return
	if replacing:
		replacing = false
		_cursor = _picked
		queue_redraw()
	else:
		_finish(null, -1)


func _finish(charm: CharmData, replace_index: int) -> void:
	_done = true
	set_process(false)
	finished.emit(charm, replace_index)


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


## The charm whose description shows: the highlighted one.
func _shown_charm() -> CharmData:
	if replacing:
		return _held.items[_cursor] if _cursor < _held.items.size() else offer[_picked]
	return offer[_cursor] if _cursor < offer.size() else null


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var mid: float = size.x / 2.0
	var count: String = "Charms %d / %d" % [_held.items.size(), Tuning.CHARM_SLOTS]
	if replacing:
		var ask: String = "Slots full: %s replaces which?" % offer[_picked].display_name
		_text(ask, Vector2(mid, TITLE_Y), ACCENT, TITLE_SIZE)
	else:
		_text(title, Vector2(mid, TITLE_Y), ACCENT, TITLE_SIZE)
	_text(count, Vector2(mid, SUBTITLE_Y), DIM_TEXT, BODY_SIZE)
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
	var shown: CharmData = _shown_charm()
	if shown != null:
		_text(shown.description, Vector2(mid, DESCRIPTION_Y), TEXT, BODY_SIZE)
	var hint: String = (
		"Up / Down to choose, Accept to take, Cancel to %s" % ("go back" if replacing else "skip")
	)
	_text(hint, Vector2(mid, HINT_Y), DIM_TEXT, BODY_SIZE)


## The icon id for a row (a charm's id), or &"" for Skip / Back (P2.33).
func row_icon(row: int) -> StringName:
	var charms: Array[CharmData] = _held.items if replacing else offer
	return charms[row].id if row < charms.size() else &""


func _width(text: String, font_size: int) -> float:
	var font: Font = ThemeDB.fallback_font
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _text(text: String, pos: Vector2, color: Color, font_size: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(pos.x - _width(text, font_size) / 2.0, pos.y)
	draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, OUTLINE_SIZE, OUTLINE
	)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
