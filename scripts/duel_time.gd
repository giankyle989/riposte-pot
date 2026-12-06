class_name DuelTime
extends RefCounted
## The one place that turns real frame time into duel time (ADR 0002). Hit stop and slow
## motion durations are real seconds. Hit stops take the max, not the sum. Hit stop overrides
## slow motion; slow motion resumes afterwards. Engine.time_scale is never used.

## Settings toggle (Phase 2). Slow motion is visual feedback and never changes a rule.
var slow_motion_enabled: bool = true

var _hit_stop_left: float = 0.0
var _slow_left: float = 0.0


func hit_stop(duration: float) -> void:
	_hit_stop_left = maxf(_hit_stop_left, duration)


func slow_motion(duration: float) -> void:
	if slow_motion_enabled:
		_slow_left = maxf(_slow_left, duration)


## Returns the duel dt for a real frame of real_dt seconds.
func step(real_dt: float) -> float:
	var real: float = clampf(real_dt, 0.0, Tuning.MAX_FRAME_DT)
	var stopped: float = minf(real, _hit_stop_left)
	_hit_stop_left -= stopped
	var rest: float = real - stopped
	var slow: float = minf(rest, _slow_left)
	_slow_left -= slow
	return slow * Tuning.SLOWMO_SCALE + (rest - slow)
