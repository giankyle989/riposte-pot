class_name StrikeArt
extends RefCounted
## Strikes in flight and their tell cues (P2.32). Every tell differs by shape and sound as well
## as color (PROJECT_CONTEXT, Tell types): a normal strike is a slim white streak, a red one a
## fat notched spearhead with "!". started() says which tells began this frame on the duel
## clock (ADR 0002), so each tell sound plays once. Decides nothing.

const OUTLINE: Color = Color("0d0812")
const OUTLINE_WIDTH: float = 1.0
## Strikes fly left, toward the hero; points are offsets from the strike's position.
const NORMAL_SHAPE: PackedVector2Array = [
	Vector2(-14.0, 0.0),
	Vector2(4.0, -3.0),
	Vector2(12.0, -1.5),
	Vector2(12.0, 1.5),
	Vector2(4.0, 3.0),
]
const RED_SHAPE: PackedVector2Array = [
	Vector2(-9.0, 0.0),
	Vector2(3.0, -8.0),
	Vector2(1.0, -3.0),
	Vector2(8.0, -3.0),
	Vector2(8.0, 3.0),
	Vector2(1.0, 3.0),
	Vector2(3.0, 8.0),
]
## The normal streak's fading trail.
const TRAIL: Vector2 = Vector2(18.0, 0.0)
const TRAIL_ALPHA: float = 0.45
## Half the trail's height where it meets the streak.
const TRAIL_WIDTH: float = 1.5

var _seen: float = -INF


## Unresolved strikes whose tell (from impact - lead) began after the last call, up to clock.
func started(strikes: Array[DuelStrike], clock: float) -> Array[DuelStrike]:
	var out: Array[DuelStrike] = []
	for s: DuelStrike in strikes:
		var tell_at: float = s.impact_time - s.lead
		if not s.resolved and tell_at > _seen and tell_at <= clock:
			out.append(s)
	_seen = maxf(_seen, clock)
	return out


static func shape(red: bool, pos: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = RED_SHAPE if red else NORMAL_SHAPE
	var out: PackedVector2Array = []
	for p: Vector2 in points:
		out.append(pos + p)
	return out


## Draws one strike in flight: its shape, a dark outline and, for normal strikes, a trail.
static func draw(canvas: CanvasItem, red: bool, pos: Vector2, color: Color) -> void:
	if not red:
		# One continuous fade behind the streak, never a separate copy (a double tell later).
		var root: Vector2 = pos + Vector2(NORMAL_SHAPE[2].x - 1.0, 0.0)
		var half: Vector2 = Vector2(0.0, TRAIL_WIDTH)
		var trail: PackedVector2Array = [root - half, root + TRAIL, root + half]
		var fade: PackedColorArray = [
			Color(color, TRAIL_ALPHA), Color(color, 0.0), Color(color, TRAIL_ALPHA)
		]
		canvas.draw_polygon(trail, fade)
	var points: PackedVector2Array = shape(red, pos)
	canvas.draw_colored_polygon(points, color)
	points.append(points[0])
	canvas.draw_polyline(points, OUTLINE, OUTLINE_WIDTH)
