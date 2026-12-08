class_name DuelFx
extends Node2D
## Screen feedback for the duel: shake, sparks, flashes and the kill-line vignette.
## Drawn above the world, below the HUD. Every shake and flash goes through `intensity`
## (the 0-100% comfort setting, P2.25). Real-time only; never touches the duel clock.

const SPARK_SPEED_MIN: float = 60.0
const SPARK_SPEED_MAX: float = 220.0
const SPARK_LIFT: float = 40.0
const SPARK_GRAVITY: float = 300.0
const SPARK_LIFE_MIN: float = 0.25
const SPARK_LIFE_MAX: float = 0.55
const SPARK_SIZE: float = 2.5
const COVER_MARGIN: float = 24.0
const VIGNETTE_COLOR: Color = Color(0.55, 0.38, 0.05)
const VIGNETTE_CLEAR_UNTIL: float = 0.45
## Kill-line vignette alpha: a steady base plus a heartbeat pulse scaled by intensity.
const VIGNETTE_BASE: float = 0.12
const VIGNETTE_PULSE: float = 0.1
## With reduce flashes on, a flash is drawn as this darken instead of its color.
const DARKEN: Color = Color(0.0, 0.0, 0.0)

## 0.0-1.0 comfort setting for shake and flash.
var intensity: float = 1.0
## Reduce flashes: flashes darken instead (still rate limited and scaled by intensity).
var reduce_flashes: bool = false
## Kill-line vignette strength this frame, 0 when off.
var vignette_alpha: float = 0.0

var _time: float = 0.0
var _shake: float = 0.0
var _flash_color: Color = Color.WHITE
var _flash_strength: float = 0.0
var _last_flash_at: float = -INF
var _sparks: Array[Dictionary] = []
var _vignette: GradientTexture2D = radial_texture(
	Color(VIGNETTE_COLOR, 0.0), VIGNETTE_COLOR, VIGNETTE_CLEAR_UNTIL
)


## Kill-line vignette alpha at heartbeat phase 0-1. The pulse follows intensity; reduce flashes
## holds the steady base with no pulse.
static func vignette(phase: float, effects: float, reduce: bool) -> float:
	if reduce:
		return VIGNETTE_BASE
	return VIGNETTE_BASE + VIGNETTE_PULSE * effects * maxf(0.0, sin(TAU * phase))


## A radial gradient from inner (center) to outer (edge), clear until `start` of the radius.
static func radial_texture(inner: Color, outer: Color, start: float) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, inner)
	gradient.set_color(1, outer)
	gradient.add_point(start, inner)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * intensity)


## Starts a flash of `strength` (0-1) unless one started less than FLASH_MIN_INTERVAL ago
## (max 3 per second).
func flash(color: Color, strength: float) -> void:
	if intensity <= 0.0 or _time - _last_flash_at < Tuning.FLASH_MIN_INTERVAL:
		return
	_last_flash_at = _time
	_flash_color = color
	_flash_strength = strength


func sparks(at: Vector2, count: int, color: Color) -> void:
	for i: int in count:
		var angle: float = randf() * TAU
		var speed: float = randf_range(SPARK_SPEED_MIN, SPARK_SPEED_MAX)
		var velocity: Vector2 = Vector2.from_angle(angle) * speed + Vector2(0.0, -SPARK_LIFT)
		var life: float = randf_range(SPARK_LIFE_MIN, SPARK_LIFE_MAX)
		_sparks.append({"pos": at, "vel": velocity, "life": life, "color": color})


## Random offset for the shaking world this frame.
func shake_offset() -> Vector2:
	return Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))


func tick(real_dt: float) -> void:
	_time += real_dt
	_shake = maxf(0.0, _shake - Tuning.SHAKE_DECAY * real_dt)
	_flash_strength = maxf(0.0, _flash_strength - Tuning.FLASH_DECAY * real_dt)
	for s: Dictionary in _sparks:
		var velocity: Vector2 = s["vel"]
		s["pos"] = (s["pos"] as Vector2) + velocity * real_dt
		s["vel"] = velocity + Vector2(0.0, SPARK_GRAVITY * real_dt)
		s["life"] = (s["life"] as float) - real_dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return (s["life"] as float) > 0.0)
	queue_redraw()


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	var cover: Rect2 = Rect2(Vector2.ZERO, view).grow(COVER_MARGIN)
	if vignette_alpha > 0.0:
		draw_texture_rect(_vignette, cover, false, Color(1.0, 1.0, 1.0, vignette_alpha))
	for s: Dictionary in _sparks:
		var color: Color = s["color"]
		color.a = clampf((s["life"] as float) * 2.0, 0.0, 1.0)
		var pos: Vector2 = s["pos"]
		draw_rect(Rect2(pos, Vector2(SPARK_SIZE, SPARK_SIZE)), color)
	if _flash_strength > 0.0:
		var flash_color: Color = DARKEN if reduce_flashes else _flash_color
		flash_color.a = Tuning.FLASH_ALPHA * intensity * _flash_strength
		draw_rect(cover, flash_color)
