class_name FoePose
extends RefCounted
## Which foe animation shows (P2.29), per body, from core strikes, events and the duel clock
## (ADR 0002). Priority: death, hit, wind-up, attack, idle. Wind-up frames spread over the
## strike's lead, so the pose is the tell's timing. It only mirrors what the core said.

const IDLE_FPS: float = 2.0
## After a strike resolves (parried, dodged or landed) the follow-through shows this long.
const ATTACK_SHOW: float = 0.22
const ATTACK_FPS: float = 12.0
## Draw damage shows the recoil this long.
const HIT_SHOW: float = 0.35
const HIT_FPS: float = 10.0
const DEATH_FPS: float = 8.0

var _attack_at: PackedFloat64Array = []
var _hit_at: PackedFloat64Array = []
var _died_at: PackedFloat64Array = []
## Strike id -> body, remembered while strikes are live (resolution events carry only the id).
var _strike_body: Dictionary = {}


func _init(bodies: int) -> void:
	for i: int in bodies:
		_attack_at.append(-INF)
		_hit_at.append(-INF)
		_died_at.append(INF)


## Remembers which body made each live strike; call before reading this frame's events.
func watch(strikes: Array[DuelStrike]) -> void:
	for s: DuelStrike in strikes:
		_strike_body[s.id] = s.body


func on_event(event: DuelEvent, clock: float) -> void:
	match event.type:
		DuelEvent.Type.PARRY_GOOD, DuelEvent.Type.PARRY_PERFECT:
			_attacked(event.strike_id, clock)
		DuelEvent.Type.HIT, DuelEvent.Type.DODGED:
			_attacked(event.strike_id, clock)
		DuelEvent.Type.DRAW_DAMAGE:
			_stamp(_hit_at, event.body, clock)
		DuelEvent.Type.BODY_DEFEATED:
			_stamp(_died_at, event.body, clock)
		DuelEvent.Type.FOE_DEFEATED:
			for i: int in _died_at.size():
				_died_at[i] = minf(_died_at[i], clock)


func pose(body: int, clock: float, strikes: Array[DuelStrike]) -> StringName:
	if clock >= _died_at[body]:
		return &"death"
	if clock - _hit_at[body] + SpriteClock.EPSILON < HIT_SHOW:
		return &"hit"
	if _winding(body, clock, strikes) != null:
		return &"wind_up"
	if clock - _attack_at[body] + SpriteClock.EPSILON < ATTACK_SHOW:
		return &"attack"
	return &"idle"


func frame(
	body: int, state: StringName, count: int, clock: float, strikes: Array[DuelStrike]
) -> int:
	match state:
		&"death":
			return SpriteClock.once_frame(count, DEATH_FPS, clock - _died_at[body])
		&"hit":
			return SpriteClock.once_frame(count, HIT_FPS, clock - _hit_at[body])
		&"wind_up":
			var s: DuelStrike = _winding(body, clock, strikes)
			if s == null:
				return 0
			return SpriteClock.spread_frame(count, s.progress(clock) * s.lead, s.lead)
		&"attack":
			return SpriteClock.once_frame(count, ATTACK_FPS, clock - _attack_at[body])
	return SpriteClock.loop_frame(count, IDLE_FPS, clock)


## The body's live strike whose tell has started and is nearest impact, or null.
func _winding(body: int, clock: float, strikes: Array[DuelStrike]) -> DuelStrike:
	var best: DuelStrike = null
	for s: DuelStrike in strikes:
		var p: float = s.progress(clock)
		if s.body != body or s.resolved or p < 0.0 or p >= 1.0:
			continue
		if best == null or p > best.progress(clock):
			best = s
	return best


func _attacked(strike_id: int, clock: float) -> void:
	if _strike_body.has(strike_id):
		_stamp(_attack_at, _strike_body[strike_id], clock)


func _stamp(times: PackedFloat64Array, body: int, clock: float) -> void:
	if body >= 0 and body < times.size():
		times[body] = clock
