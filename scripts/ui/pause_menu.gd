class_name PauseMenu
extends Control
## Pause menu (P2.26): Resume, Settings, Quit run. Used over a paused duel and on the map.
## Up/Down picks (wraps), Accept chooses, Cancel or pause (Esc, B, Start) resumes. Settings
## opens over the menu; Quit run asks first with No selected. The menu only reports: its owner
## resumes the duel or ends the run. Placeholder text UI.

signal resumed
signal quit_confirmed

enum Row { RESUME, SETTINGS, QUIT }

const SETTINGS_SCENE: PackedScene = preload("res://scenes/ui/settings.tscn")
const SHADE: Color = Color(0.04, 0.02, 0.08, 0.75)
const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("b9aec9")
const OUTLINE: Color = Color("0d0812")
const TITLE_SIZE: int = 24
const BODY_SIZE: int = 14
const OUTLINE_SIZE: int = 4
const TITLE_Y: float = 120.0
const ROWS_Y: float = 165.0
const ROW_GAP: float = 28.0
const HINT_Y: float = 334.0
const CURSOR_GAP: float = 16.0

var cursor: int = 0
## True while asking whether to quit the run.
var confirming: bool = false
## Draw an opaque background (on the map, where nothing is under the menu).
var opaque: bool = false

var _settings: SettingsScreen = null
var _done: bool = false
## False on the first frame, so the press that opened the menu does not also close it.
var _input_ready: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func rows() -> PackedStringArray:
	if confirming:
		return PackedStringArray(["No, keep playing", "Yes, quit the run"])
	return PackedStringArray(["Resume", "Settings", "Quit run"])


func settings_open() -> bool:
	return _settings != null


func move_selection(step: int) -> void:
	cursor = posmod(cursor + step, rows().size())
	queue_redraw()


func confirm() -> void:
	if _done or settings_open():
		return
	if confirming:
		if cursor == 1:
			_done = true
			quit_confirmed.emit()
		else:
			_leave_question()
		return
	match cursor:
		Row.RESUME:
			_resume()
		Row.SETTINGS:
			_settings = SETTINGS_SCENE.instantiate() as SettingsScreen
			_settings.closed.connect(close_settings)
			add_child(_settings)
		Row.QUIT:
			confirming = true
			cursor = 0
	queue_redraw()


## Cancel: out of the question, or resume. Ignored while the settings are open.
func back() -> void:
	if _done or settings_open():
		return
	if confirming:
		_leave_question()
	else:
		_resume()


func close_settings() -> void:
	if _settings != null:
		_settings.queue_free()
		_settings = null
	cursor = Row.SETTINGS
	# The press that closed the settings must not also act here.
	_input_ready = false
	queue_redraw()


func _leave_question() -> void:
	confirming = false
	cursor = Row.QUIT
	queue_redraw()


func _resume() -> void:
	_done = true
	resumed.emit()


func _process(_delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		return
	if settings_open():
		return
	if Input.is_action_just_pressed("ui_up"):
		move_selection(-1)
	elif Input.is_action_just_pressed("ui_down"):
		move_selection(1)
	elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("parry"):
		confirm()
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause"):
		back()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK if opaque else SHADE)
	var mid: float = size.x / 2.0
	var title: String = "Quit the run? It will be lost." if confirming else "Paused"
	_text(title, Vector2(mid, TITLE_Y), TEXT, TITLE_SIZE)
	var labels: PackedStringArray = rows()
	for i: int in labels.size():
		var at: Vector2 = Vector2(mid, ROWS_Y + i * ROW_GAP)
		var selected: bool = i == cursor
		_text(labels[i], at, TEXT if selected else DIM_TEXT, BODY_SIZE)
		if selected:
			var width: float = _width(labels[i], BODY_SIZE)
			_text(">", at - Vector2(width / 2.0 + CURSOR_GAP, 0.0), TEXT, BODY_SIZE)
	var hint: String = (
		"Up / Down to choose, Accept to pick, Cancel to %s"
		% ("go back" if confirming else "resume")
	)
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
