class_name DuelHud
extends Control
## Duel HUD: hero HP, foe HP bar, Ki meter with kill line, prompt, popups, pause and end text.
## Draws core state and core events only; never judges timing (docs/ARCHITECTURE.md).

const TEXT: Color = Color("f3eadb")
const DIM_TEXT: Color = Color("d8cde6")
const GOLD: Color = Act1Palette.KILL_GOLD
const HP_ON: Color = Color("e8a0b0")
const HP_OFF: Color = Color("3a2a44")
## Bone, clear of tell red, grab purple and kill gold (P2.32, ADR 0008).
const FOE_BAR: Color = Color("d8ccb4")
const KI: Color = Act1Palette.KI_CREAM
## The Ki meter's scabbard frame: dark lacquer, at most 2 px (P2.33).
const SCABBARD: Color = Act1Palette.COLORS["k"]
const SCABBARD_EDGE: float = 2.0
const BAR_BACK: Color = Color("2a1a2e")
const METER_BACK: Color = Color(0.08, 0.05, 0.11, 0.85)
const BUST_COLOR: Color = Color("ff8a3c")
const MISS_COLOR: Color = Color("b9aec9")
const DODGE_COLOR: Color = Color("7fd1b9")
const RED: Color = Act1Palette.TELL_RED
## Dark outline so popups stay readable over any background.
const TEXT_OUTLINE: Color = Color("0d0812")
const TEXT_OUTLINE_SIZE: int = 4
const OVERLAY: Color = Color(0.04, 0.02, 0.08, 0.7)

const MARGIN: float = 16.0
const PIP_RADIUS: float = 6.0
const PIP_STEP: float = 18.0
const BAR_WIDTH: float = 220.0
const BAR_HEIGHT: float = 9.0
## Gap between the twins' bars when the foe has two bodies.
const BAR_GAP: float = 8.0
const METER_X: float = 60.0
const METER_Y: float = 318.0
const METER_WIDTH: float = 520.0
const METER_HEIGHT: float = 10.0
const METER_HEADROOM_HP: float = 1.6
const METER_HEADROOM_KI: float = 1.1
## Tutorial banner (P2.24): above the popups and the strike path, below the HP bars.
const BANNER_Y: float = 100.0
const BANNER_SECONDS: float = 3.5
const BANNER_SIZE: int = 15
const POPUP_RISE: float = 28.0
const POPUP_FADE: float = 1.1
const POPUP_AT: Vector2 = Vector2(215.0, 185.0)
const BIG_POPUP_AT: Vector2 = Vector2(320.0, 150.0)
const DAMAGE_AT: Vector2 = Vector2(470.0, 140.0)
const PULSE_SPEED: float = 10.0

var paused: bool = false
## The last-used device is a gamepad, so glyphs name its buttons.
var gamepad: bool = false
## The first kill line ever: the kill prompt is the long tutorial one while the line holds.
var kill_long: bool = false

var _model: DuelModel
var _foe: FoeData
var _popups: Array[Dictionary] = []
var _time: float = 0.0
var _gold: int = 0
var _banner: String = ""
var _banner_left: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_duel(model: DuelModel, foe: FoeData) -> void:
	_model = model
	_foe = foe
	_popups.clear()
	_gold = 0
	_banner = ""
	kill_long = false


## Shows a tutorial prompt (TutorialPrompts id), replacing any shown one; "" shows nothing.
func show_prompt(id: String) -> void:
	if id == "":
		return
	_banner = id
	_banner_left = BANNER_SECONDS


## Action name to its button glyph on the last-used device.
func glyphs() -> Dictionary:
	var joy: String = Input.get_joy_name(0) if gamepad else ""
	var device: Dictionary = InputGlyphs.device_for(Meta.prompt_style, gamepad, joy)
	var result: Dictionary = {}
	for action: StringName in [&"parry", &"dodge", &"draw"]:
		result[action] = InputGlyphs.label(action, device["gamepad"], device["joy"])
	return result


## Advances popup fades in real time.
func tick(delta: float) -> void:
	_time += delta
	_banner_left -= delta
	for p: Dictionary in _popups:
		p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, -POPUP_RISE * delta)
		p["alpha"] = (p["alpha"] as float) - delta / POPUP_FADE
	_popups = _popups.filter(func(p: Dictionary) -> bool: return (p["alpha"] as float) > 0.0)
	queue_redraw()


func on_event(event: DuelEvent) -> void:
	match event.type:
		DuelEvent.Type.PARRY_PERFECT:
			_pop(
				"PERFECT x%s" % _model.modifiers().parry_mult(true, _model.hero_hp),
				POPUP_AT,
				KI,
				22
			)
		DuelEvent.Type.PARRY_GOOD:
			var auto: String = "AUTO " if event.cause == DuelEvent.Cause.AUTO else ""
			_pop(
				"%sgood x%s" % [auto, _model.modifiers().parry_mult(false, _model.hero_hp)],
				POPUP_AT,
				TEXT,
				17
			)
		DuelEvent.Type.WHIFF:
			var miss: String = "EARLY" if event.cause == DuelEvent.Cause.EARLY else "WHIFF"
			if event.amount > 0.0:
				# Masked Duelist: the whiff cost part of the pot.
				miss += " -%s Ki" % NumberFormat.short(event.amount)
			_pop(miss, POPUP_AT, MISS_COLOR, 18)
		DuelEvent.Type.LOCKED:
			_pop("LOCKED", POPUP_AT, MISS_COLOR, 14)
		DuelEvent.Type.DODGED:
			_pop("dodged", POPUP_AT, DODGE_COLOR, 14)
		DuelEvent.Type.HIT:
			_pop(
				_cause_text(event.cause),
				POPUP_AT,
				RED if event.cause == DuelEvent.Cause.RED else TEXT,
				18
			)
		DuelEvent.Type.BUST:
			var why: String = "(%s)" % _cause_text(event.cause)
			_pop(
				"BUST! %s Ki exploded %s" % [NumberFormat.short(event.amount), why],
				BIG_POPUP_AT,
				BUST_COLOR,
				20
			)
			# The HP cost differs by foe (Oni Brute: 3), so it is always shown.
			_pop("-%d HP" % event.hp_lost, BIG_POPUP_AT + Vector2(0.0, 24.0), BUST_COLOR, 14)
		DuelEvent.Type.DRAW_CANCELLED:
			_pop("draw broken", BIG_POPUP_AT + Vector2(0.0, 44.0), BUST_COLOR, 14)
		DuelEvent.Type.DRAW_DAMAGE:
			var size: int = int(16.0 + 8.0 * log(event.amount + 1.0) / log(10.0))
			# Gold only for the draw that kills (ADR 0008).
			var killed: bool = not _model.bodies.alive(event.body)
			_pop(
				NumberFormat.short(event.amount), DAMAGE_AT, GOLD if killed else KI, mini(size, 64)
			)
		DuelEvent.Type.PHASE_CHANGE:
			_pop("PHASE %d" % (event.phase + 1), BIG_POPUP_AT, TEXT, 22)
		DuelEvent.Type.HEAL:
			var heal_at: Vector2 = DAMAGE_AT + Vector2(0.0, 24.0)
			_pop("+%s HP" % NumberFormat.short(event.amount), heal_at, DODGE_COLOR, 18)
		DuelEvent.Type.OMEN_COIN:
			var lucky: bool = event.amount > 1.0
			_pop("COIN x%s" % event.amount, BIG_POPUP_AT, KI if lucky else MISS_COLOR, 20)
		DuelEvent.Type.HERO_HEAL:
			_pop("+%d HP" % int(event.amount), POPUP_AT + Vector2(0.0, 24.0), DODGE_COLOR, 16)
		DuelEvent.Type.BODY_DEFEATED:
			_pop("ONE TWIN DOWN", BIG_POPUP_AT, TEXT, 20)
		DuelEvent.Type.FOE_DEFEATED:
			_gold = event.gold
			_pop("%s DEFEATED" % _foe.display_name.to_upper(), BIG_POPUP_AT, KI, 24)


func _cause_text(cause: DuelEvent.Cause) -> String:
	match cause:
		DuelEvent.Cause.LATE:
			return "LATE"
		DuelEvent.Cause.RED:
			return "! RED: dodge it"
		DuelEvent.Cause.EARLY:
			return "EARLY"
	return "hit"


func _pop(text: String, pos: Vector2, color: Color, size: int) -> void:
	_popups.append({"text": text, "pos": pos, "color": color, "size": size, "alpha": 1.0})


# --- Drawing ---


func _draw() -> void:
	if _model == null:
		return
	_draw_hero_hp()
	_draw_foe_bar()
	_draw_meter()
	_draw_prompt()
	if _banner_left > 0.0 and _model.state == DuelModel.State.FIGHTING:
		var banner: String = TutorialPrompts.text(_banner, glyphs())
		_text(
			banner, Vector2(size.x / 2.0, BANNER_Y), TEXT, BANNER_SIZE, HORIZONTAL_ALIGNMENT_CENTER
		)
	for p: Dictionary in _popups:
		var color: Color = p["color"]
		color.a = p["alpha"]
		_text(p["text"], p["pos"], color, p["size"], HORIZONTAL_ALIGNMENT_CENTER)
	# While paused the pause menu (P2.26) draws over the HUD.
	if paused:
		return
	if _model.state == DuelModel.State.WON:
		_draw_overlay(
			"%s defeated" % _foe.display_name, "+%d gold. Press parry to continue" % _gold
		)
	elif _model.state == DuelModel.State.LOST:
		_draw_overlay("You fell", "Press parry to continue")


func _draw_hero_hp() -> void:
	for i: int in _model.hero_max_hp:
		var center: Vector2 = Vector2(MARGIN + PIP_RADIUS + i * PIP_STEP, MARGIN + PIP_RADIUS)
		draw_circle(center, PIP_RADIUS, HP_ON if i < _model.hero_hp else HP_OFF)
	if _model.streak > 1:
		_text(
			"streak %d" % _model.streak, Vector2(MARGIN, 46.0), TEXT, 14, HORIZONTAL_ALIGNMENT_LEFT
		)


func _draw_foe_bar() -> void:
	var right: float = size.x - MARGIN
	var x: float = right - BAR_WIDTH
	_text(_foe.display_name, Vector2(right, 22.0), TEXT, 15, HORIZONTAL_ALIGNMENT_RIGHT)
	# One bar per body, left to right; only the targeted body's bar glows at the kill line.
	var count: int = _model.bodies.hp.size()
	var width: float = (BAR_WIDTH - BAR_GAP * (count - 1)) / count
	for body: int in count:
		var bx: float = x + body * (width + BAR_GAP)
		draw_rect(Rect2(bx, 30.0, width, BAR_HEIGHT), BAR_BACK)
		var share: float = _model.bodies.hp[body] / _model.bodies.max_hp
		var bar_color: Color = FOE_BAR
		if _model.kill_reached() and body == _model.bodies.target:
			bar_color = GOLD.lerp(TEXT, 0.5 + 0.5 * sin(_time * PULSE_SPEED))
			draw_rect(Rect2(bx - 2.0, 28.0, width + 4.0, BAR_HEIGHT + 4.0), GOLD, false, 2.0)
		draw_rect(Rect2(bx, 30.0, width * clampf(share, 0.0, 1.0), BAR_HEIGHT), bar_color)
	# Boss phase thresholds: a tick where each phase change (and its heal) begins.
	for k: int in range(1, _foe.phase_count):
		var tick_x: float = x + BAR_WIDTH * _model.phase_threshold(k) / _model.foe_max_hp
		draw_rect(Rect2(tick_x - 1.0, 27.0, 2.0, BAR_HEIGHT + 6.0), TEXT)
	var hp_text: String = (
		"%s / %s HP"
		% [NumberFormat.short(_model.foe_hp, true), NumberFormat.short(_model.foe_max_hp, true)]
	)
	_text(hp_text, Vector2(right, 56.0), TEXT, 13, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_meter() -> void:
	var damage: float = _model.draw_damage()
	# The kill line is the targeted body's HP (the whole foe unless it has twins).
	var kill_hp: float = _model.target_hp()
	var top: float = maxf(maxf(kill_hp * METER_HEADROOM_HP, damage * METER_HEADROOM_KI), 1.0)
	draw_rect(Rect2(METER_X - 4.0, METER_Y - 4.0, METER_WIDTH + 8.0, 18.0), METER_BACK)
	_draw_scabbard()
	var fill: float = METER_WIDTH * minf(1.0, damage / top)
	var ki: Color = Act1Palette.ki_color(_model.kill_reached())
	draw_rect(Rect2(METER_X, METER_Y, fill, METER_HEIGHT), ki)
	if kill_hp > 0.0:
		var kill_x: float = METER_X + METER_WIDTH * minf(1.0, kill_hp / top)
		draw_rect(Rect2(kill_x - 1.5, METER_Y - 8.0, 3.0, 26.0), GOLD)
		_text("kill", Vector2(kill_x, METER_Y - 11.0), GOLD, 12, HORIZONTAL_ALIGNMENT_CENTER)
	_text(
		"%s Ki" % NumberFormat.short(_model.ki),
		Vector2(METER_X, METER_Y - 10.0),
		ki,
		18,
		HORIZONTAL_ALIGNMENT_LEFT
	)


## Ki meter art (P2.33): the meter is a sheathed blade. A dark lacquer frame, an iron tsuba at
## the left and a scabbard tip at the right, all darker than the cream fill and the gold kill
## marker, which stay the brightest things in the strip (ADR 0008).
func _draw_scabbard() -> void:
	var frame: Rect2 = Rect2(METER_X - 4.0, METER_Y - 4.0, METER_WIDTH + 8.0, 18.0)
	draw_rect(frame, SCABBARD, false, SCABBARD_EDGE)
	var mid_y: float = METER_Y + METER_HEIGHT / 2.0
	var half: float = IconArt.SIZE / 2.0
	var tsuba: Vector2 = Vector2(frame.position.x - half + 2.0, mid_y)
	IconArt.draw_centered(self, &"meter_tsuba", tsuba, 1.0)
	IconArt.draw_centered(self, &"meter_tip", Vector2(frame.end.x + half - 3.0, mid_y), 1.0)


func _draw_prompt() -> void:
	if _model.state != DuelModel.State.FIGHTING:
		return
	var message: String = ""
	var color: Color = DIM_TEXT
	if not _model.kill_reached():
		kill_long = false
	if _model.kill_reached():
		message = TutorialPrompts.kill_text(kill_long, glyphs()[&"draw"])
		color = GOLD
	elif _model.ki > 0.0:
		message = "%d%% of the kill" % int(100.0 * _model.draw_damage() / _model.target_hp())
	_text(message, Vector2(size.x / 2.0, METER_Y + 32.0), color, 14, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_overlay(title: String, subtitle: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), OVERLAY)
	_text(title, Vector2(size.x / 2.0, size.y / 2.0), TEXT, 30, HORIZONTAL_ALIGNMENT_CENTER)
	_text(
		subtitle,
		Vector2(size.x / 2.0, size.y / 2.0 + 28.0),
		DIM_TEXT,
		14,
		HORIZONTAL_ALIGNMENT_CENTER
	)


func _text(
	text: String, pos: Vector2, color: Color, font_size: int, align: HorizontalAlignment
) -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var x: float = pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	var at: Vector2 = Vector2(x, pos.y)
	draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, TEXT_OUTLINE_SIZE, TEXT_OUTLINE
	)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
