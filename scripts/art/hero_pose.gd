class_name HeroPose
extends RefCounted
## Which hero animation shows (P2.28), from core events and duel-clock time (ADR 0002).
## Priority: draw, hit, dodge, parry, idle. It only mirrors what the core said happened.

const IDLE_FPS: float = 2.0
## A parry press (good, perfect or whiff) shows the guard this long.
const PARRY_SHOW: float = 0.25
const PARRY_FPS: float = 12.0
## A hit or bust shows the recoil this long.
const HIT_SHOW: float = 0.3
const HIT_FPS: float = 10.0
const DODGE_FPS: float = 10.0

var _parry_at: float = -INF
var _hit_at: float = -INF
var _dodge_at: float = -INF


func on_event(type: DuelEvent.Type, clock: float) -> void:
	match type:
		DuelEvent.Type.PARRY_GOOD, DuelEvent.Type.PARRY_PERFECT, DuelEvent.Type.WHIFF:
			_parry_at = clock
		DuelEvent.Type.HIT, DuelEvent.Type.BUST:
			_hit_at = clock
		DuelEvent.Type.DODGE:
			_dodge_at = clock


func pose(clock: float, drawing: bool, evasive: bool) -> StringName:
	if drawing:
		return &"draw"
	if clock - _hit_at + SpriteClock.EPSILON < HIT_SHOW:
		return &"hit"
	if evasive:
		return &"dodge"
	if clock - _parry_at + SpriteClock.EPSILON < PARRY_SHOW:
		return &"parry"
	return &"idle"


func frame(state: StringName, count: int, clock: float, draw_elapsed: float) -> int:
	match state:
		&"draw":
			return SpriteClock.spread_frame(count, draw_elapsed, Tuning.DRAW_CINEMATIC_DURATION)
		&"hit":
			return SpriteClock.once_frame(count, HIT_FPS, clock - _hit_at)
		&"dodge":
			return SpriteClock.once_frame(count, DODGE_FPS, clock - _dodge_at)
		&"parry":
			return SpriteClock.once_frame(count, PARRY_FPS, clock - _parry_at)
	return SpriteClock.loop_frame(count, IDLE_FPS, clock)
