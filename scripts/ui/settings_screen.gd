class_name SettingsScreen
extends Control
## Settings (P2.25; PROJECT_CONTEXT "Settings menu"): volumes, window mode, shake and flash
## intensity, reduce flashes, slow motion and button prompt style. Up/Down picks a row (wraps),
## Left/Right changes it, Accept toggles or cycles, Back or Cancel (Esc, B) or pause (Start)
## closes. Each change applies and saves at once, so a crash keeps it. Placeholder text UI.

signal closed

enum Row { MASTER, MUSIC, SFX, WINDOW, EFFECTS, REDUCE_FLASHES, SLOW_MOTION, PROMPTS, BACK }

const LABELS: Array[String] = [
	"Master volume",
	"Music volume",
	"SFX volume",
	"Window",
	"Shake and flash",
	"Reduce flashes",
	"Slow motion",
	"Button prompts",
	"Back",
]
const PERCENT_FIELDS: Dictionary = {
	Row.MASTER: "master_volume",
	Row.MUSIC: "music_volume",
	Row.SFX: "sfx_volume",
	Row.EFFECTS: "effects_intensity",
}
const BOOL_FIELDS: Dictionary = {
	Row.WINDOW: "fullscreen",
	Row.REDUCE_FLASHES: "reduce_flashes",
	Row.SLOW_MOTION: "slow_motion",
}
const STYLE_NAMES: Array[String] = ["Auto", "Keyboard", "Xbox", "PlayStation"]
const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("b9aec9")
const ACCENT: Color = Color("c9d1e0")
const OUTLINE: Color = Color("0d0812")
const TITLE_SIZE: int = 18
const BODY_SIZE: int = 12
const OUTLINE_SIZE: int = 4
const TITLE_Y: float = 40.0
const ROWS_Y: float = 80.0
const ROW_GAP: float = 24.0
const HINT_Y: float = 334.0
const CURSOR_GAP: float = 16.0

## The selected row.
var cursor: int = 0

## The Meta to edit: the autoload in the game, a scratch instance in tests.
var _meta: Node = null
var _done: bool = false
## False on the first frame, so the press that opened this screen does not also close it.
var _input_ready: bool = false


func setup(meta: Node) -> void:
	_meta = meta


func _ready() -> void:
	if _meta == null:
		_meta = Meta
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func rows() -> PackedStringArray:
	var result: PackedStringArray = []
	for row: int in LABELS.size():
		var value: String = _value(row)
		result.append(LABELS[row] if value == "" else "%s  %s" % [LABELS[row], value])
	return result


func move_selection(step: int) -> void:
	cursor = posmod(cursor + step, LABELS.size())
	queue_redraw()


## Left (-1) or Right (+1) on the selected row.
func change(step: int) -> void:
	if _done:
		return
	if PERCENT_FIELDS.has(cursor):
		var field: String = PERCENT_FIELDS[cursor]
		var value: int = _meta.get(field) + step * Meta.SETTING_STEP
		_meta.set(field, clampi(value, 0, Meta.SETTING_MAX))
	elif BOOL_FIELDS.has(cursor):
		_meta.set(BOOL_FIELDS[cursor], not _meta.get(BOOL_FIELDS[cursor]))
	elif cursor == Row.PROMPTS:
		_meta.prompt_style = posmod(_meta.prompt_style + step, STYLE_NAMES.size())
	else:
		return
	_meta.apply_settings()
	_meta.save()
	queue_redraw()


## Accept: toggles a switch, cycles the prompt style, or closes on Back. Sliders ignore it.
func confirm() -> void:
	if cursor == Row.BACK:
		back()
	elif not PERCENT_FIELDS.has(cursor):
		change(1)


func back() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	closed.emit()


func _value(row: int) -> String:
	if PERCENT_FIELDS.has(row):
		return "%d%%" % _meta.get(PERCENT_FIELDS[row])
	match row:
		Row.WINDOW:
			return "Fullscreen" if _meta.fullscreen else "Windowed"
		Row.REDUCE_FLASHES, Row.SLOW_MOTION:
			return "On" if _meta.get(BOOL_FIELDS[row]) else "Off"
		Row.PROMPTS:
			return STYLE_NAMES[_meta.prompt_style]
	return ""


func _process(_delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		return
	if Input.is_action_just_pressed("ui_up"):
		move_selection(-1)
	elif Input.is_action_just_pressed("ui_down"):
		move_selection(1)
	elif Input.is_action_just_pressed("ui_left"):
		change(-1)
	elif Input.is_action_just_pressed("ui_right"):
		change(1)
	elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("parry"):
		confirm()
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause"):
		back()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var mid: float = size.x / 2.0
	_text("Settings", Vector2(mid, TITLE_Y), ACCENT, TITLE_SIZE)
	var labels: PackedStringArray = rows()
	for i: int in labels.size():
		var at: Vector2 = Vector2(mid, ROWS_Y + i * ROW_GAP)
		var selected: bool = i == cursor
		_text(labels[i], at, TEXT if selected else DIM_TEXT, BODY_SIZE)
		if selected:
			var width: float = _width(labels[i], BODY_SIZE)
			_text(">", at - Vector2(width / 2.0 + CURSOR_GAP, 0.0), TEXT, BODY_SIZE)
	var hint: String = "Up / Down to choose, Left / Right to change, Cancel to go back"
	_text(hint, Vector2(mid, HINT_Y), DIM_TEXT, BODY_SIZE)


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
