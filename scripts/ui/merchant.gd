class_name MerchantScreen
extends Control
## Merchant (P2.19): the stock's charms and omens (each sold once), unlimited heals, and Leave.
## Buying with full slots asks which held charm or omen to replace (or Back). The screen asks;
## MainFlow buys through RunState, whose MerchantStock holds every rule, then calls refresh().
## Gold, HP and slots are read from RunState. Placeholder text until the UI art.

signal buy_charm(index: int, replace_index: int)
signal buy_omen(index: int, replace_index: int)
signal buy_heal
signal left

enum Kind { CHARM, OMEN, HEAL, LEAVE }

const BACK: Color = Color("1d1530")
const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("b9aec9")
const ACCENT: Color = Color("8fb8e8")
const OUTLINE: Color = Color("0d0812")
const TITLE_SIZE: int = 18
const BODY_SIZE: int = 12
const OUTLINE_SIZE: int = 4
const TITLE_Y: float = 40.0
const STATUS_Y: float = 62.0
const ROWS_Y: float = 100.0
const ROW_GAP: float = 22.0
const DESCRIPTION_Y: float = 290.0
const MESSAGE_Y: float = 310.0
const HINT_Y: float = 334.0
const CURSOR_GAP: float = 16.0

var stock: MerchantStock = null
## True while choosing which held charm or omen the picked item replaces.
var replacing: bool = false
## The last refusal ("Not enough gold", "HP is full", "Sold"), cleared by the next move.
var message: String = ""

var _cursor: int = 0
var _picked: int = 0
var _done: bool = false
## False on the first frame, so the press that opened this screen does not also buy.
var _input_ready: bool = false


func setup(merchant_stock: MerchantStock) -> void:
	stock = merchant_stock


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What row `row` of the shop list sells, and the index within its kind.
func _kind(row: int) -> Kind:
	if row < stock.charms.size():
		return Kind.CHARM
	if row < stock.charms.size() + stock.omens.size():
		return Kind.OMEN
	return Kind.HEAL if row == stock.charms.size() + stock.omens.size() else Kind.LEAVE


func _index(row: int) -> int:
	return row if _kind(row) == Kind.CHARM else row - stock.charms.size()


## The selectable rows, top to bottom.
func rows() -> PackedStringArray:
	var result: PackedStringArray = []
	if replacing:
		var held: Array = _held_for(_picked)
		for item: Resource in held:
			result.append("Replace %s" % item.get("display_name"))
		result.append("Back")
		return result
	for i: int in stock.charms.size():
		var price: String = "sold" if stock.charm_sold[i] else "%dg" % stock.charms[i].price
		result.append("%s  %s" % [stock.charms[i].display_name, price])
	for i: int in stock.omens.size():
		var price: String = "sold" if stock.omen_sold[i] else "%dg" % Tuning.OMEN_PRICE
		result.append("%s  %s" % [stock.omens[i].display_name, price])
	result.append("Heal %d HP  %dg" % [Tuning.HEAL_HP, Tuning.HEAL_PRICE])
	result.append("Leave")
	return result


## The held items a pick from shop row `row` would replace.
func _held_for(row: int) -> Array:
	return RunState.charms.items if _kind(row) == Kind.CHARM else RunState.omens.items


func move_selection(step: int) -> void:
	_cursor = clampi(_cursor + step, 0, rows().size() - 1)
	message = ""
	queue_redraw()


func confirm() -> void:
	if _done:
		return
	if replacing:
		if _cursor == rows().size() - 1:
			back()
		else:
			_ask(_picked, _cursor)
		return
	var gold: int = RunState.gold
	match _kind(_cursor):
		Kind.LEAVE:
			_leave()
		Kind.HEAL:
			message = stock.heal_block(gold, RunState.hp, RunState.max_hp)
			if message == "":
				buy_heal.emit()
		Kind.CHARM:
			message = stock.charm_block(_index(_cursor), gold)
			if message == "" and RunState.charms.is_full():
				_start_replace()
			elif message == "":
				_ask(_cursor, -1)
		Kind.OMEN:
			message = stock.omen_block(_index(_cursor), gold)
			if message == "" and RunState.omens.is_full():
				_start_replace()
			elif message == "":
				_ask(_cursor, -1)
	queue_redraw()


## Cancel: from the replace list back to the shop; from the shop, leave.
func back() -> void:
	if _done:
		return
	if replacing:
		replacing = false
		_cursor = _picked
		queue_redraw()
	else:
		_leave()


## Called by MainFlow after a buy; `bought` false means the buy was refused.
func refresh(bought: bool) -> void:
	if replacing:
		replacing = false
		_cursor = _picked
	message = "" if bought else "Could not buy that"
	queue_redraw()


func _start_replace() -> void:
	_picked = _cursor
	replacing = true
	_cursor = 0


func _ask(row: int, replace_index: int) -> void:
	if _kind(row) == Kind.CHARM:
		buy_charm.emit(_index(row), replace_index)
	else:
		buy_omen.emit(_index(row), replace_index)
	if replacing:
		replacing = false
		_cursor = _picked


func _leave() -> void:
	_done = true
	set_process(false)
	left.emit()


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


## The description under the list: the highlighted item's, or the replaced one's.
func _description() -> String:
	if replacing:
		var held: Array = _held_for(_picked)
		if _cursor < held.size():
			return held[_cursor].get("description")
		return ""
	match _kind(_cursor):
		Kind.CHARM:
			return stock.charms[_index(_cursor)].description
		Kind.OMEN:
			return stock.omens[_index(_cursor)].description
		Kind.HEAL:
			return "Restore %d HP, up to your max." % Tuning.HEAL_HP
	return ""


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var mid: float = size.x / 2.0
	var title: String = "Merchant"
	if replacing:
		title = "Slots full: %s replaces which?" % _shop_name(_picked)
	_text(title, Vector2(mid, TITLE_Y), ACCENT, TITLE_SIZE)
	var status: String = (
		"HP %d / %d    Gold %d    Charms %d / %d    Omens %d / %d"
		% [
			RunState.hp,
			RunState.max_hp,
			RunState.gold,
			RunState.charms.items.size(),
			Tuning.CHARM_SLOTS,
			RunState.omens.items.size(),
			Tuning.OMEN_SLOTS,
		]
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
		"Up / Down to choose, Accept to buy, Cancel to %s" % ("go back" if replacing else "leave")
	)
	_text(hint, Vector2(mid, HINT_Y), DIM_TEXT, BODY_SIZE)


func _shop_name(row: int) -> String:
	if _kind(row) == Kind.CHARM:
		return stock.charms[_index(row)].display_name
	return stock.omens[_index(row)].display_name


## The icon id for a row (the charm's or omen's id), or &"" for heal, Leave and Back (P2.33).
func row_icon(row: int) -> StringName:
	if replacing:
		var held: Array = _held_for(_picked)
		return StringName(held[row].get("id")) if row < held.size() else &""
	if row < stock.charms.size():
		return stock.charms[row].id
	if row < stock.charms.size() + stock.omens.size():
		return stock.omens[row - stock.charms.size()].id
	return &""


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
