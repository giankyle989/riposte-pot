extends Node2D
## Duel view: reads input, feeds the core (presses, then advance), draws the world from core
## state, and hands core events to the HUD. Holds no gameplay rules (docs/ARCHITECTURE.md).
## Placeholder shapes until the Phase 2 art; layout follows the browser demo.

const HERO_X: float = 170.0
const FOE_X: float = 470.0
const GROUND_Y: float = 270.0
const RING: Vector2 = Vector2(215.0, 225.0)
const RING_RADIUS: float = 16.0
const STRIKE_START: Vector2 = Vector2(440.0, 195.0)
const STRIKE_DRAW_MAX_PROGRESS: float = 1.15
const TELL_FLASH_SECONDS: float = 0.18
const PARRY_RING_FADE: float = 0.35
const DODGE_OFFSET: float = 18.0
const DASH_OUT_END: float = 0.3
const DASH_HOLD_END: float = 0.8
const DASH_PAST_FOE: float = 40.0
const DARKEN_MAX: float = 0.6
const DARKEN_RATE: float = 3.0
const SLASH_SHOW: float = 0.25
const SLASH_FADE: float = 0.4

const SKY: Color = Color("2a1b47")
const HORIZON: Color = Color("9b3a4a")
const GROUND: Color = Color("24152a")
const HERO_COLOR: Color = Color("3d5a80")
const FOE_COLOR: Color = Color("a0522d")
const TELL_WHITE: Color = Color("ffffff")
const TELL_RED: Color = Color("ff4d5e")
const STRIKE_COLOR: Color = Color("f3f7ff")
const GOLD: Color = Color("f2c14e")
const RING_COLOR: Color = Color(0.95, 0.92, 0.86, 0.6)
const RING_LOCKED: Color = Color("6b5f86")
const DODGE_BAR: Color = Color(0.5, 0.82, 0.72, 0.8)
const SLASH_COLOR: Color = Color(1.0, 0.98, 0.92)

@export var foe: FoeData

var _model: DuelModel
var _hud: DuelHud
var _paused: bool = false
var _pause_pending: bool = false


func _ready() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_hud = DuelHud.new()
	layer.add_child(_hud)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_start_duel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _model != null and not _model.is_over():
		_request_pause()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		if _paused:
			_paused = false
		elif not _model.is_over():
			_request_pause()
	if _model.is_over():
		if Input.is_action_just_pressed("parry"):
			_start_duel()
	elif not _paused:
		_feed_input()
		_model.advance(minf(delta, Tuning.MAX_FRAME_DT))
		for event: DuelEvent in _model.take_events():
			_hud.on_event(event)
		if _pause_pending and _model.state != DuelModel.State.DRAWING:
			_paused = true
			_pause_pending = false
	_hud.paused = _paused
	_hud.tick(delta)
	queue_redraw()


func _start_duel() -> void:
	# Each Phase 1 duel is a fresh fight; run HP via RunState comes with the Phase 2 run flow.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	_model = DuelModel.new(foe, rng, Tuning.HERO_START_HP, Tuning.HERO_MAX_HP)
	_paused = false
	_pause_pending = false
	_hud.show_duel(_model, foe)


func _feed_input() -> void:
	# Presses are judged at the clock before this frame's advance (ADR 0002).
	if Input.is_action_just_pressed("parry"):
		_model.press_parry()
	if Input.is_action_just_pressed("dodge"):
		_model.press_dodge()
	if Input.is_action_just_pressed("draw"):
		_model.press_draw()


## Pause waits for the draw cinematic to end.
func _request_pause() -> void:
	if _model.state == DuelModel.State.DRAWING:
		_pause_pending = true
	else:
		_paused = true


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and not _model.is_over():
		_request_pause()


# --- Drawing ---


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(0.0, 0.0, view.x, GROUND_Y * 0.55), SKY)
	draw_rect(Rect2(0.0, GROUND_Y * 0.55, view.x, GROUND_Y * 0.45), HORIZON)
	draw_rect(Rect2(0.0, GROUND_Y, view.x, view.y - GROUND_Y), GROUND)
	_draw_foe()
	_draw_hero()
	if _model.state != DuelModel.State.DRAWING:
		draw_arc(
			RING, RING_RADIUS, 0.0, TAU, 32, RING_LOCKED if _model.is_locked() else RING_COLOR, 2.0
		)
	_draw_strikes()
	if _model.state == DuelModel.State.DRAWING:
		_draw_cinematic(view)


func _draw_foe() -> void:
	var color: Color = FOE_COLOR
	var red_tell: bool = false
	for s: DuelStrike in _model.strikes:
		var shown: float = s.progress(_model.clock) * s.lead
		if not s.resolved and shown >= 0.0 and shown < TELL_FLASH_SECONDS:
			color = TELL_RED if s.red else TELL_WHITE
			red_tell = red_tell or s.red
	_draw_fighter(FOE_X, color)
	if red_tell:
		_draw_mark(Vector2(FOE_X, GROUND_Y - 110.0), "!", TELL_RED, 32)
	if _model.is_over() and _model.state == DuelModel.State.WON:
		draw_line(
			Vector2(FOE_X - 20.0, GROUND_Y - 4.0),
			Vector2(FOE_X + 20.0, GROUND_Y - 4.0),
			FOE_COLOR,
			6.0
		)


func _draw_hero() -> void:
	var x: float = HERO_X
	var color: Color = HERO_COLOR
	if _model.state == DuelModel.State.DRAWING:
		x = _dash_x(_model.draw_elapsed())
	elif _model.is_evasive():
		x -= DODGE_OFFSET
		color.a = 0.45
	_draw_fighter(x, color)
	var cooldown: float = _model.dodge_cooldown_left()
	if cooldown > 0.0 and _model.state == DuelModel.State.FIGHTING:
		var width: float = 40.0 * cooldown / Tuning.DODGE_COOLDOWN
		draw_rect(Rect2(HERO_X - 20.0, GROUND_Y + 8.0, width, 3.0), DODGE_BAR)


func _dash_x(elapsed: float) -> float:
	var far: float = FOE_X + DASH_PAST_FOE
	if elapsed < DASH_OUT_END:
		return lerpf(HERO_X, far, elapsed / DASH_OUT_END)
	if elapsed < DASH_HOLD_END:
		return far
	var back: float = (elapsed - DASH_HOLD_END) / (Tuning.DRAW_CINEMATIC_DURATION - DASH_HOLD_END)
	return lerpf(far, HERO_X, clampf(back, 0.0, 1.0))


func _draw_fighter(x: float, color: Color) -> void:
	draw_rect(Rect2(x - 12.0, GROUND_Y - 68.0, 24.0, 68.0), color)
	draw_circle(Vector2(x, GROUND_Y - 78.0), 9.0, color.lightened(0.3))


func _draw_strikes() -> void:
	for s: DuelStrike in _model.strikes:
		if s.parried:
			var age: float = _model.clock - s.resolved_at
			if age < PARRY_RING_FADE:
				var fade: Color = GOLD
				fade.a = 1.0 - age / PARRY_RING_FADE
				draw_arc(RING, RING_RADIUS + 40.0 * age, 0.0, TAU, 32, fade, 3.0)
			continue
		if s.resolved:
			continue
		var p: float = s.progress(_model.clock)
		if p < 0.0 or p > STRIKE_DRAW_MAX_PROGRESS:
			continue
		var pos: Vector2 = STRIKE_START.lerp(RING, p)
		var color: Color = TELL_RED if s.red else STRIKE_COLOR
		var shape: PackedVector2Array = PackedVector2Array(
			[pos + Vector2(-10.0, 0.0), pos + Vector2(12.0, -5.0), pos + Vector2(12.0, 5.0)]
		)
		draw_colored_polygon(shape, color)
		if s.red:
			_draw_mark(pos + Vector2(0.0, -12.0), "!", TELL_RED, 16)


func _draw_cinematic(view: Vector2) -> void:
	var elapsed: float = _model.draw_elapsed()
	draw_rect(
		Rect2(Vector2.ZERO, view), Color(0.02, 0.01, 0.05, minf(DARKEN_MAX, elapsed * DARKEN_RATE))
	)
	if elapsed > SLASH_SHOW:
		var slash: Color = SLASH_COLOR
		slash.a = clampf(1.0 - (elapsed - Tuning.DRAW_DAMAGE_DELAY) / SLASH_FADE, 0.0, 1.0)
		draw_line(
			Vector2(HERO_X + 20.0, GROUND_Y - 90.0),
			Vector2(FOE_X + 60.0, GROUND_Y - 20.0),
			slash,
			3.0
		)
	_draw_fighter(_dash_x(elapsed), HERO_COLOR)


func _draw_mark(pos: Vector2, text: String, color: Color, size: int) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, size, color)
