class_name DuelView
extends Node2D
## Duel view: reads input, feeds the core (presses, then advance), draws the world from core
## state, and hands core events to the HUD. Holds no gameplay rules (docs/ARCHITECTURE.md).
## Placeholder shapes until the Phase 2 art; layout follows the browser demo.

## Emitted once, when the player confirms the result overlay. hero_hp already includes the win
## heal; biggest_draw is the largest draw damage this duel, tallied for the end screen.
signal finished(won: bool, hero_hp: int, gold: int, biggest_draw: float)

const HERO_X: float = 170.0
const FOE_X: float = 470.0
## Twin Kunoichi: the twins stand this far apart, centred on FOE_X.
const TWIN_SPACING: float = 64.0
const TARGET_MARK: Color = Color("f3eadb")
const GROUND_Y: float = 270.0
const RING: Vector2 = Vector2(215.0, 225.0)
const RING_RADIUS: float = 16.0
const STRIKE_START: Vector2 = Vector2(440.0, 195.0)
const STRIKE_DRAW_MAX_PROGRESS: float = 1.15
const TELL_FLASH_SECONDS: float = 0.18
const PARRY_RING_FADE: float = 0.35
const DODGE_OFFSET: float = 18.0
const DASH_OUT_END: float = 0.2
const DASH_HOLD_END: float = 0.8
const DASH_PAST_FOE: float = 40.0
const DARKEN_MAX: float = 0.6
## Darken ramps in over DARKEN_IN, then fades out from DASH_HOLD_END to the end of the cinematic.
const DARKEN_IN: float = 0.15
const SLASH_SHOW: float = 0.2
const SLASH_GROW: float = 0.1

const SKY: Color = Color("2a1b47")
## Placeholder dusk band. Not red: red is reserved for the unparryable tell, and the red tell
## needs at least 3:1 contrast against what it flies over.
const HORIZON: Color = Color("3f3560")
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
const SPARK_WHITE: Color = Color("ffffff")
const BUST_ORANGE: Color = Color("ff8a3c")
const TEXT_OUTLINE: Color = Color("0d0812")
const TEXT_OUTLINE_SIZE: int = 4
const SPARKS_GOOD: int = 10
const SPARKS_PERFECT: int = 18
const SPARKS_BUST: int = 30
const HERO_CHEST: Vector2 = Vector2(0.0, -50.0)
## Glow radius = min(GLOW_MAX, GLOW_BASE + GLOW_PER_DECADE * log10(Ki + 1)) + GLOW_PAD (v4).
const GLOW_BASE: float = 10.0
const GLOW_PER_DECADE: float = 10.0
const GLOW_MAX: float = 70.0
const GLOW_PAD: float = 24.0
const GLOW_INNER: Color = Color(0.95, 0.76, 0.31, 0.55)
const VIGNETTE_BASE: float = 0.12
const VIGNETTE_PULSE: float = 0.1
const WORLD_MARGIN: float = 24.0

@export var foe: FoeData

## Inputs set by setup() before the duel enters the tree. Without setup (duel.tscn run alone)
## the duel uses a full-HP hero and a random seed.
var start_hp: int = Tuning.HERO_START_HP
var start_max_hp: int = Tuning.HERO_MAX_HP
var _rng: RandomNumberGenerator = null
var _model: DuelModel
var _gold: int = 0
var _biggest_draw: float = 0.0
var _finished: bool = false
## False on the first frame, so a press that opened this screen is not also a parry.
var _input_ready: bool = false
var _hud: DuelHud
var _time: DuelTime
var _fx: DuelFx
var _sound: DuelSound
var _paused: bool = false
var _pause_pending: bool = false
## Heartbeat phase 0-1 while the kill line is reached, -1 when it is not.
var _heart_phase: float = -1.0
var _glow: GradientTexture2D = DuelFx.radial_texture(GLOW_INNER, Color(GLOW_INNER, 0.0), 0.0)


func _ready() -> void:
	_fx = DuelFx.new()
	add_child(_fx)
	_sound = DuelSound.new()
	add_child(_sound)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_hud = DuelHud.new()
	layer.add_child(_hud)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_start_duel()


## Call before add_child: the duel builds its model in _ready.
func setup(duel_foe: FoeData, hp: int, max_hp: int, rng: RandomNumberGenerator) -> void:
	foe = duel_foe
	start_hp = hp
	start_max_hp = max_hp
	_rng = rng


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _model != null and not _model.is_over():
		_request_pause()


func _process(delta: float) -> void:
	if not _input_ready:
		_input_ready = true
		_draw_frame(delta)
		return
	if Input.is_action_just_pressed("pause"):
		if _paused:
			_paused = false
		elif not _model.is_over():
			_request_pause()
	if _model.is_over():
		if Input.is_action_just_pressed("parry") and not _finished:
			_finished = true
			finished.emit(_model.state == DuelModel.State.WON, _model.hero_hp, _gold, _biggest_draw)
	elif not _paused:
		_feed_input()
		_model.advance(_time.step(delta))
		for event: DuelEvent in _model.take_events():
			_tally(event)
			_hud.on_event(event)
			_play_feel(event)
		if _pause_pending and _model.state != DuelModel.State.DRAWING:
			_paused = true
			_pause_pending = false
	_draw_frame(delta)


func _draw_frame(delta: float) -> void:
	_update_heartbeat(delta)
	_fx.tick(delta)
	position = _fx.shake_offset()
	_hud.paused = _paused
	_hud.tick(delta)
	queue_redraw()


func _start_duel() -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	_model = DuelModel.new(foe, _rng, start_hp, start_max_hp)
	_time = DuelTime.new()
	_heart_phase = -1.0
	_paused = false
	_pause_pending = false
	_hud.show_duel(_model, foe)


## Remembers what the end screen needs; reads core events, decides nothing.
func _tally(event: DuelEvent) -> void:
	if event.type == DuelEvent.Type.DRAW_DAMAGE:
		_biggest_draw = maxf(_biggest_draw, event.amount)
	elif event.type == DuelEvent.Type.FOE_DEFEATED:
		_gold = event.gold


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


## Hit stop, slow motion, shake, sparks, flash and sound for one core event.
func _play_feel(event: DuelEvent) -> void:
	match event.type:
		DuelEvent.Type.PARRY_GOOD:
			_time.hit_stop(Tuning.HITSTOP_GOOD)
			_fx.shake(Tuning.SHAKE_GOOD)
			_fx.sparks(RING, SPARKS_GOOD, SPARK_WHITE)
			_sound.parry(false, _model.streak)
		DuelEvent.Type.PARRY_PERFECT:
			_time.hit_stop(Tuning.HITSTOP_PERFECT)
			_fx.shake(Tuning.SHAKE_PERFECT)
			_fx.sparks(RING, SPARKS_PERFECT, GOLD)
			_sound.parry(true, _model.streak)
		DuelEvent.Type.SLOWMO:
			_time.slow_motion(Tuning.PERFECT_SLOWMO_DURATION)
		DuelEvent.Type.WHIFF:
			_sound.whiff()
		DuelEvent.Type.DODGE:
			_sound.dodge()
		DuelEvent.Type.HIT:
			_fx.shake(Tuning.SHAKE_HIT)
			_sound.hit()
		DuelEvent.Type.BUST:
			_fx.shake(Tuning.SHAKE_BUST)
			_fx.flash(BUST_ORANGE, Tuning.FLASH_BUST)
			_fx.sparks(Vector2(HERO_X, GROUND_Y) + HERO_CHEST, SPARKS_BUST, BUST_ORANGE)
			_sound.bust()
		DuelEvent.Type.DRAW_START:
			_sound.sheathe()
		DuelEvent.Type.DRAW_DAMAGE:
			var decades: float = log(event.amount + 1.0) / log(10.0)
			_fx.shake(
				minf(
					Tuning.SHAKE_DRAW_MAX,
					Tuning.SHAKE_DRAW_BASE + Tuning.SHAKE_DRAW_PER_DECADE * decades
				)
			)
			_fx.flash(SPARK_WHITE, Tuning.FLASH_DRAW)
			_time.slow_motion(Tuning.DRAW_SLOWMO_DURATION)
			_sound.slash()


## Heartbeat sound and dark gold vignette pulse while the kill line is reached.
func _update_heartbeat(real_dt: float) -> void:
	var kill: bool = _model.state == DuelModel.State.FIGHTING and _model.kill_reached()
	if not kill or _paused:
		if not kill:
			_heart_phase = -1.0
		_fx.vignette_alpha = 0.0 if not kill else _fx.vignette_alpha
		return
	if _heart_phase < 0.0:
		_heart_phase = 0.0
		_sound.heartbeat()
	else:
		_heart_phase += real_dt / Tuning.HEARTBEAT_PERIOD
		if _heart_phase >= 1.0:
			_heart_phase -= 1.0
			_sound.heartbeat()
	_fx.vignette_alpha = VIGNETTE_BASE + VIGNETTE_PULSE * maxf(0.0, sin(TAU * _heart_phase))


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and not _model.is_over():
		_request_pause()


# --- Drawing ---


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	var m: float = WORLD_MARGIN
	draw_rect(Rect2(-m, -m, view.x + 2.0 * m, GROUND_Y * 0.55 + m), SKY)
	draw_rect(Rect2(-m, GROUND_Y * 0.55, view.x + 2.0 * m, GROUND_Y * 0.45), HORIZON)
	draw_rect(Rect2(-m, GROUND_Y, view.x + 2.0 * m, view.y - GROUND_Y + m), GROUND)
	for body: int in _model.bodies.hp.size():
		_draw_body(body, _model.bodies.hp.size())
	_draw_hero_glow()
	_draw_hero()
	if _model.state != DuelModel.State.DRAWING:
		draw_arc(
			RING, RING_RADIUS, 0.0, TAU, 32, RING_LOCKED if _model.is_locked() else RING_COLOR, 2.0
		)
	_draw_strikes()
	if _model.state == DuelModel.State.DRAWING:
		_draw_cinematic(view)


## One body of the foe: its own tells, a fallen bar once down, and (twins only) a neutral
## marker over the body a draw would hit.
func _draw_body(body: int, count: int) -> void:
	var x: float = _foe_x(body)
	if not _model.bodies.alive(body):
		draw_line(
			Vector2(x - 20.0, GROUND_Y - 4.0), Vector2(x + 20.0, GROUND_Y - 4.0), FOE_COLOR, 6.0
		)
		return
	var color: Color = FOE_COLOR
	var red_tell: bool = false
	for s: DuelStrike in _model.strikes:
		var shown: float = s.progress(_model.clock) * s.lead
		if s.body == body and not s.resolved and shown >= 0.0 and shown < TELL_FLASH_SECONDS:
			color = TELL_RED if s.red else TELL_WHITE
			red_tell = red_tell or s.red
	_draw_fighter(x, color)
	if red_tell:
		_draw_mark(Vector2(x, GROUND_Y - 110.0), "!", TELL_RED, 32)
	if count > 1 and body == _model.bodies.target:
		var tip: Vector2 = Vector2(x, GROUND_Y - 96.0)
		draw_colored_polygon(
			PackedVector2Array([tip, tip + Vector2(-6.0, -9.0), tip + Vector2(6.0, -9.0)]),
			TARGET_MARK
		)


func _foe_x(body: int) -> float:
	var count: int = _model.bodies.hp.size()
	return FOE_X + (body - (count - 1) / 2.0) * TWIN_SPACING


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


## Gold glow around the hero whose radius grows with log10(Ki).
func _draw_hero_glow() -> void:
	if _model.ki <= 0.0:
		return
	var decades: float = log(_model.ki + 1.0) / log(10.0)
	var radius: float = minf(GLOW_MAX, GLOW_BASE + GLOW_PER_DECADE * decades) + GLOW_PAD
	var center: Vector2 = Vector2(HERO_X, GROUND_Y) + HERO_CHEST
	var half: Vector2 = Vector2(radius, radius)
	draw_texture_rect(_glow, Rect2(center - half, half * 2.0), false)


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
		var start: Vector2 = STRIKE_START + Vector2(_foe_x(s.body) - FOE_X, 0.0)
		var pos: Vector2 = start.lerp(RING, p)
		var color: Color = TELL_RED if s.red else STRIKE_COLOR
		var shape: PackedVector2Array = PackedVector2Array(
			[pos + Vector2(-10.0, 0.0), pos + Vector2(12.0, -5.0), pos + Vector2(12.0, 5.0)]
		)
		draw_colored_polygon(shape, color)
		if s.red:
			_draw_mark(pos + Vector2(0.0, -12.0), "!", TELL_RED, 16)


func _draw_cinematic(view: Vector2) -> void:
	var elapsed: float = _model.draw_elapsed()
	var fade_out: float = (
		(elapsed - DASH_HOLD_END) / (Tuning.DRAW_CINEMATIC_DURATION - DASH_HOLD_END)
	)
	var dark: float = minf(1.0, elapsed / DARKEN_IN) * clampf(1.0 - fade_out, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.01, 0.05, DARKEN_MAX * dark))
	if elapsed >= SLASH_SHOW:
		var grow: float = minf(1.0, (elapsed - SLASH_SHOW) / SLASH_GROW)
		var from: Vector2 = Vector2(HERO_X + 20.0, GROUND_Y - 90.0)
		var to: Vector2 = Vector2(FOE_X + 60.0, GROUND_Y - 20.0)
		var slash: Color = SLASH_COLOR
		slash.a = dark
		draw_line(from, from.lerp(to, grow), slash, 3.0)
	_draw_fighter(_dash_x(elapsed), HERO_COLOR)


func _draw_mark(pos: Vector2, text: String, color: Color, size: int) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string_outline(
		font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, size, TEXT_OUTLINE_SIZE, TEXT_OUTLINE
	)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, size, color)
