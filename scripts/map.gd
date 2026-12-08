class_name MapScreen
extends Control
## Act map screen (P2.5): draws the generated act map left to right, highlights the reachable
## stops, and lets the player pick one with up/down and confirm (keyboard or gamepad).
## Placeholder shapes and letters until the icon art (P2.31). Decides nothing about the run:
## which lanes are reachable comes from ActMap.next_lanes.
## Left/right picks a held omen to arm (P2.17.1); it is sent only with a fight stop.

## omen_index is the held-omen slot to arm, or -1 (none, or the stop is not a fight).
signal stop_chosen(lane: int, omen_index: int)
## The pause button (Esc / Start) on the map opens the settings (P2.25).
signal settings_requested

const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("b9aec9")
const LINK: Color = Color(0.85, 0.82, 0.9, 0.25)
const PATH: Color = Color("f3eadb")
const CURSOR: Color = Color("ffffff")
const OUTLINE: Color = Color("0d0812")
## Colours avoid red, purple and gold (PROJECT_CONTEXT colour reservation); shape and letter
## carry the type too.
const STOP_COLORS: Dictionary = {
	MapStop.Type.DUEL: Color("c9d1e0"),
	MapStop.Type.ELITE: Color("e8873c"),
	MapStop.Type.SHRINE: Color("7fd1b9"),
	MapStop.Type.MERCHANT: Color("8fb8e8"),
	MapStop.Type.REST: Color("a8d672"),
}
const STOP_LETTERS: Dictionary = {
	MapStop.Type.DUEL: "D",
	MapStop.Type.ELITE: "E",
	MapStop.Type.SHRINE: "S",
	MapStop.Type.MERCHANT: "M",
	MapStop.Type.REST: "R",
}
const BOSS_COLOR: Color = Color("e8e2d0")
const LEFT: float = 48.0
const RIGHT: float = 592.0
const MID_Y: float = 190.0
const LANE_GAP: float = 64.0
const ICON_RADIUS: float = 11.0
const BOSS_RADIUS: float = 16.0
const RING_PAD: float = 5.0
const DIM_ALPHA: float = 0.35
const LINK_WIDTH: float = 1.0
const PATH_WIDTH: float = 3.0
const RING_WIDTH: float = 2.0
const TITLE_SIZE: int = 18
const BODY_SIZE: int = 12
const LETTER_SIZE: int = 12
const OUTLINE_SIZE: int = 4
const HEADER_Y: float = 36.0
const HINT_Y: float = 316.0
const LEGEND_Y: float = 344.0
const CURSOR_GAP: float = 8.0
const OMEN_Y: float = 280.0
const OMEN_DESC_Y: float = 297.0
const OMEN_MARK_GAP: float = 6.0

## Lanes the player may pick now, top to bottom.
var selectable: Array[int] = []
## One-line message, for example "Shrine: not open yet".
var notice: String = ""
## The held-omen slot picked to arm, or -1 for none. Always none when the map opens.
var omen_choice: int = -1

var _map: ActMap = null
var _column: int = 0
var _path: Array[int] = []
var _cursor: int = 0
var _omens: Array[OmenData] = []
var _chosen: bool = false
## False on the first frame, so the press that opened this screen does not also choose a stop.
var _input_ready: bool = false


## Call before add_child. `column` is the column to pick from; `last_lane` the lane visited in
## the column before (-1 at the start); `path` the lanes visited so far; `omens` the held omens.
func setup(
	map: ActMap,
	column: int,
	last_lane: int,
	path: Array[int],
	message: String,
	omens: Array[OmenData] = []
) -> void:
	_map = map
	_omens = omens.duplicate()
	_column = column
	_path = path.duplicate()
	notice = message
	selectable = map.next_lanes(column, last_lane)
	_cursor = 0
	if last_lane >= 0:
		for i: int in selectable.size():
			if absi(selectable[i] - last_lane) < absi(selectable[_cursor] - last_lane):
				_cursor = i


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## True when the only stop left is the act's boss.
func at_boss() -> bool:
	return _column >= _map.columns.size()


func cursor_lane() -> int:
	return selectable[_cursor]


func move_selection(step: int) -> void:
	_cursor = clampi(_cursor + step, 0, selectable.size() - 1)
	queue_redraw()


## True when the stop under the cursor is a fight (duel, elite or boss), so an omen can be armed.
func omen_usable() -> bool:
	return at_boss() or _map.columns[_column][cursor_lane()].is_fight()


## Steps the omen choice through none, slot 1, slot 2, ... and wraps; step -1 goes backwards.
func cycle_omen(step: int) -> void:
	if _omens.is_empty():
		return
	omen_choice = posmod(omen_choice + 1 + step, _omens.size() + 1) - 1
	queue_redraw()


## "none", or the chosen omen's name and slot ("Coin Slip (slot 1)"), so duplicates differ.
func omen_label() -> String:
	if omen_choice < 0:
		return "none"
	return "%s (slot %d)" % [_omens[omen_choice].display_name, omen_choice + 1]


func confirm() -> void:
	if _chosen:
		return
	_chosen = true
	set_process(false)
	stop_chosen.emit(cursor_lane(), omen_choice if omen_usable() else -1)


func _process(_delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		return
	if Input.is_action_just_pressed("ui_up"):
		move_selection(-1)
	elif Input.is_action_just_pressed("ui_down"):
		move_selection(1)
	elif Input.is_action_just_pressed("pause"):
		_chosen = true
		set_process(false)
		settings_requested.emit()
	elif Input.is_action_just_pressed("ui_left"):
		cycle_omen(-1)
	elif Input.is_action_just_pressed("ui_right"):
		cycle_omen(1)
	elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("parry"):
		confirm()


# --- Drawing ---


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	if _map == null:
		return
	_draw_links()
	for c: int in _map.columns.size():
		for stop: MapStop in _map.columns[c]:
			_draw_stop(stop)
	_draw_boss()
	var header: String = (
		"Act 1    HP %d / %d    Gold %d" % [RunState.hp, RunState.max_hp, RunState.gold]
	)
	_text(header, Vector2(size.x / 2.0, HEADER_Y), TEXT, TITLE_SIZE)
	_draw_omen_line()
	_text(_hint(), Vector2(size.x / 2.0, HINT_Y), TEXT, BODY_SIZE)
	var legend: String = "D duel   E elite   S shrine   M merchant   R rest   B boss"
	_text(legend, Vector2(size.x / 2.0, LEGEND_Y), DIM_TEXT, BODY_SIZE)


func _hint() -> String:
	if notice != "":
		return notice + "    Esc / Start: settings"
	if omen_choice >= 0 and omen_usable():
		return "Accept: fight with %s" % _omens[omen_choice].display_name
	var parts: Array[String] = ["Esc / Start: settings"]
	if _column == 0:
		parts.append("Up / Down to choose, Accept to go")
	if not _omens.is_empty():
		parts.append("Left / Right: omen")
	return "    ".join(parts)


## The omen picker: hidden with no omens held, dimmed (not faded) over a non-fight stop.
func _draw_omen_line() -> void:
	if _omens.is_empty():
		return
	var mid: float = size.x / 2.0
	if not omen_usable():
		_text("Omen: only before a duel", Vector2(mid, OMEN_Y), DIM_TEXT, BODY_SIZE)
		return
	_text("Omen: < %s >" % omen_label(), Vector2(mid, OMEN_Y), TEXT, BODY_SIZE)
	if omen_choice >= 0:
		var description: String = _omens[omen_choice].description
		_text(description, Vector2(mid, OMEN_DESC_Y), DIM_TEXT, BODY_SIZE)


func _column_x(column: int) -> float:
	# The boss sits one step after the last column.
	return lerpf(LEFT, RIGHT, float(column) / _map.columns.size())


func _stop_pos(column: int, lane: int) -> Vector2:
	var lanes: int = _map.columns[column].size()
	return Vector2(_column_x(column), MID_Y + (lane - (lanes - 1) / 2.0) * LANE_GAP)


func _boss_pos() -> Vector2:
	return Vector2(_column_x(_map.columns.size()), MID_Y)


func _visited(stop: MapStop) -> bool:
	return stop.column < _path.size() and _path[stop.column] == stop.lane


func _draw_links() -> void:
	var last: int = _map.columns.size() - 1
	for c: int in _map.columns.size():
		for stop: MapStop in _map.columns[c]:
			var from: Vector2 = _stop_pos(c, stop.lane)
			for lane: int in stop.next:
				var to: Vector2 = _boss_pos() if c == last else _stop_pos(c + 1, lane)
				var on_path: bool = (
					_visited(stop) and (c == last or c + 1 < _path.size() and _path[c + 1] == lane)
				)
				draw_line(
					from, to, PATH if on_path else LINK, PATH_WIDTH if on_path else LINK_WIDTH
				)


func _draw_stop(stop: MapStop) -> void:
	var pos: Vector2 = _stop_pos(stop.column, stop.lane)
	var color: Color = STOP_COLORS[stop.type]
	var reachable: bool = stop.column == _column and selectable.has(stop.lane)
	var past_or_future: bool = not reachable and not _visited(stop)
	if past_or_future:
		color.a = DIM_ALPHA
	match stop.type:
		MapStop.Type.ELITE:
			_draw_diamond(pos, ICON_RADIUS, color)
		MapStop.Type.SHRINE:
			_draw_triangle(pos, ICON_RADIUS, color)
		MapStop.Type.MERCHANT:
			draw_rect(
				Rect2(pos - Vector2.ONE * ICON_RADIUS, Vector2.ONE * ICON_RADIUS * 2.0), color
			)
		MapStop.Type.REST:
			draw_arc(pos, ICON_RADIUS - RING_WIDTH, 0.0, TAU, 24, color, RING_WIDTH * 2.0)
		_:
			draw_circle(pos, ICON_RADIUS, color)
	var letter: Color = TEXT if not past_or_future else Color(TEXT, DIM_ALPHA)
	_text(STOP_LETTERS[stop.type], pos + Vector2(0.0, LETTER_SIZE / 3.0), letter, LETTER_SIZE)
	if reachable:
		draw_arc(pos, ICON_RADIUS + RING_PAD, 0.0, TAU, 24, CURSOR, RING_WIDTH)
		if stop.lane == cursor_lane():
			var at: Vector2 = pos - Vector2(ICON_RADIUS + RING_PAD + CURSOR_GAP, -LETTER_SIZE / 3.0)
			_text(">", at, CURSOR, TITLE_SIZE)
			draw_arc(pos, ICON_RADIUS + RING_PAD * 2.0, 0.0, TAU, 24, CURSOR, RING_WIDTH)
			_draw_omen_mark(pos, ICON_RADIUS)


func _draw_boss() -> void:
	var pos: Vector2 = _boss_pos()
	draw_circle(pos, BOSS_RADIUS, BOSS_COLOR if at_boss() else Color(BOSS_COLOR, DIM_ALPHA))
	_text("B", pos + Vector2(0.0, LETTER_SIZE / 3.0), TEXT, LETTER_SIZE)
	if at_boss():
		draw_arc(pos, BOSS_RADIUS + RING_PAD, 0.0, TAU, 32, CURSOR, RING_WIDTH)
		draw_arc(pos, BOSS_RADIUS + RING_PAD * 2.0, 0.0, TAU, 32, CURSOR, RING_WIDTH)
		var at: Vector2 = pos - Vector2(BOSS_RADIUS + RING_PAD + CURSOR_GAP, -LETTER_SIZE / 3.0)
		_text(">", at, CURSOR, TITLE_SIZE)
		_draw_omen_mark(pos, BOSS_RADIUS)


## A star above the cursor's stop while an omen will be armed there.
func _draw_omen_mark(pos: Vector2, radius: float) -> void:
	if omen_choice >= 0 and omen_usable():
		var at: Vector2 = pos - Vector2(0.0, radius + RING_PAD * 2.0 + OMEN_MARK_GAP)
		_text("*", at, CURSOR, TITLE_SIZE)


func _draw_diamond(pos: Vector2, r: float, color: Color) -> void:
	var points: PackedVector2Array = [
		pos + Vector2(0.0, -r), pos + Vector2(r, 0.0), pos + Vector2(0.0, r), pos + Vector2(-r, 0.0)
	]
	draw_colored_polygon(points, color)


func _draw_triangle(pos: Vector2, r: float, color: Color) -> void:
	var points: PackedVector2Array = [
		pos + Vector2(0.0, -r), pos + Vector2(r, r), pos + Vector2(-r, r)
	]
	draw_colored_polygon(points, color)


func _text(text: String, pos: Vector2, color: Color, font_size: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var at: Vector2 = Vector2(pos.x - width / 2.0, pos.y)
	draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, OUTLINE_SIZE, OUTLINE
	)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
