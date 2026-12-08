class_name SpriteClock
extends RefCounted
## Picks a sprite frame from duel-clock time (P2.27). Time always comes from the duel model,
## never from frame counts or AnimationPlayer (ADR 0002). Pure and stateless.

## Absorbs float error so a time exactly on a frame boundary lands on the later frame.
const EPSILON: float = 0.000001


## A looping animation at fps frames per second.
static func loop_frame(count: int, fps: float, t: float) -> int:
	if count <= 1 or t <= 0.0:
		return 0
	return int(floor(t * fps + EPSILON)) % count


## A one-shot animation at fps that holds its last frame.
static func once_frame(count: int, fps: float, t: float) -> int:
	if count <= 1 or t <= 0.0:
		return 0
	return mini(int(floor(t * fps + EPSILON)), count - 1)


## A wind-up: count frames spread evenly over duration (the strike lead), last frame held.
static func spread_frame(count: int, t: float, duration: float) -> int:
	if count <= 1 or t <= 0.0:
		return 0
	if duration <= 0.0 or t >= duration:
		return count - 1
	return mini(int(floor(t / duration * count + EPSILON)), count - 1)
