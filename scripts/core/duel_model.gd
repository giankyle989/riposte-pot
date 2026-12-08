class_name DuelModel
extends RefCounted
## The rules of one duel (docs/PROJECT_CONTEXT.md, "The duel"). Pure logic: time comes in
## through advance(dt), randomness through the injected RNG, and outcomes go out as events.
## A moment at time T is handled only once the clock is strictly past T, so a press made
## exactly at T still sees the state before T (window bounds are inclusive).

enum State { FIGHTING, DRAWING, WON, LOST }

## Scheduled moment kinds inside advance(); internal.
enum Moment { NONE, PHRASE, IMPACT, LATE, DRAW_DAMAGE, DRAW_END }

var clock: float = 0.0
var ki: float = 0.0
## Total HP left over all bodies, and its starting value.
var foe_hp: float = 0.0
var foe_max_hp: float = 0.0
## HP per body and the draw target (Twin Kunoichi has 2 bodies).
var bodies: FoeBodies
## Boss phase, 0 first (FoeData.phase_count; Akaoni Warlord has 3).
var phase: int = 0
var hero_hp: int = 0
var hero_max_hp: int = 0
var strikes: Array[DuelStrike] = []
var streak: int = 0
var state: State = State.FIGHTING

var _foe: FoeData
var _mods: DuelModifiers
var _rng: RandomNumberGenerator
var _events: Array[DuelEvent] = []
var _next_phrase_at: float = 0.0
var _next_strike_id: int = 0
var _lockout_until: float = -INF
var _dodge_start: float = -INF
var _evasive_until: float = -INF
var _dodge_ready_at: float = -INF
var _perfects_in_streak: int = 0
var _draw_started_at: float = -INF
var _draw_pot: float = 0.0
var _draw_damage_done: bool = false
var _foe_killed: bool = false
var _gold: int = 0
var _draw_target: int = 0
var _busts: int = 0
## Draws pressed and HP-costing hits taken, for the first-draw and first-hit omens.
var _draws: int = 0
var _hp_hits: int = 0
var _draw_omen: float = 1.0


## mods: the build's modifiers; null means the base rules.
func _init(
	foe: FoeData, rng: RandomNumberGenerator, hp: int, max_hp: int, mods: DuelModifiers = null
) -> void:
	_foe = foe
	_mods = mods if mods != null else DuelModifiers.new()
	_rng = rng
	foe_max_hp = foe.hp * _mods.foe_hp_mult
	foe_hp = foe_max_hp
	bodies = FoeBodies.new(foe_max_hp, foe.bodies)
	hero_hp = hp
	hero_max_hp = max_hp
	_next_phrase_at = Tuning.DUEL_FIRST_PHRASE_DELAY
	if foe.phrases.is_empty():
		_next_phrase_at = INF


# --- Commands ---


func advance(dt: float) -> void:
	var target: float = clock + maxf(dt, 0.0)
	while not is_over() and _step(target):
		pass
	clock = target


func press_parry() -> void:
	if state != State.FIGHTING or is_evasive():
		return
	if is_locked():
		_emit(DuelEvent.new(DuelEvent.Type.LOCKED))
		return
	var best: DuelStrike = null
	var best_distance: float = INF
	for s: DuelStrike in strikes:
		var distance: float = absf(s.impact_time - clock)
		if not s.resolved and distance <= _good_window() and distance < best_distance:
			best = s
			best_distance = distance
	if best == null:
		DuelOutcomes.whiff(self)
		return
	# The kill line the player saw at the press, before a twin retargets.
	var at_line: bool = kill_reached()
	_resolve(best)
	if best.red:
		DuelOutcomes.hit(self, DuelEvent.Cause.RED, best.id)
		return
	_parry(best, best_distance <= _mods.perfect_window(), at_line)


## A parry lands: a pressed one, or an automatic one (cause AUTO, always good).
func _parry(
	strike: DuelStrike, perfect: bool, at_line: bool, cause: DuelEvent.Cause = DuelEvent.Cause.NONE
) -> void:
	strike.parried = true
	ki = (ki + strike.damage) * _mods.parry_mult(perfect, hero_hp)
	if at_line:
		ki *= _mods.ride_line_mult
	streak += 1
	var type: DuelEvent.Type = (
		DuelEvent.Type.PARRY_PERFECT if perfect else DuelEvent.Type.PARRY_GOOD
	)
	var event: DuelEvent = DuelEvent.new(type, cause, strike.id)
	event.amount = ki
	_emit(event)
	if perfect:
		_perfects_in_streak += 1
		if _perfects_in_streak % Tuning.PERFECT_SLOWMO_EVERY == 0:
			_emit(DuelEvent.new(DuelEvent.Type.SLOWMO))


func press_dodge() -> void:
	if state != State.FIGHTING or clock < _dodge_ready_at:
		return
	_dodge_start = clock
	_evasive_until = clock + Tuning.DODGE_DURATION
	_dodge_ready_at = clock + Tuning.DODGE_COOLDOWN
	_emit(DuelEvent.new(DuelEvent.Type.DODGE))


func press_draw() -> void:
	if state != State.FIGHTING or ki <= 0.0:
		return
	state = State.DRAWING
	_draw_started_at = clock
	_draw_pot = ki
	_draw_omen = _first_draw_mult()
	if _draws == 0 and _mods.coin_win_mult > 0.0:
		var won: bool = _rng.randf() < _mods.coin_chance
		var coin: DuelEvent = DuelEvent.new(DuelEvent.Type.OMEN_COIN)
		coin.amount = _mods.coin_win_mult if won else _mods.coin_lose_mult
		_draw_omen *= coin.amount
		_emit(coin)
	_draws += 1
	_draw_target = bodies.target
	_draw_damage_done = false
	ki = 0.0
	_reset_streak()
	_evasive_until = -INF
	# No panic escape: strikes this close to impact still resolve; the rest are cancelled.
	var kept: Array[DuelStrike] = []
	for s: DuelStrike in strikes:
		if not s.resolved and s.impact_time - clock <= _good_window():
			kept.append(s)
	strikes = kept
	var event: DuelEvent = DuelEvent.new(DuelEvent.Type.DRAW_START)
	event.amount = _draw_pot
	_emit(event)


func take_events() -> Array[DuelEvent]:
	var out: Array[DuelEvent] = _events
	_events = []
	return out


# --- Queries ---


func modifiers() -> DuelModifiers:
	return _mods


## What a draw now would deal: the pot times the build's draw multiplier.
func draw_damage() -> float:
	return ki * _mods.draw_mult * _first_draw_mult()


## Five-Fold's multiplier while the first draw is still to come; the coin is never counted.
func _first_draw_mult() -> float:
	return _mods.first_draw_mult if _draws == 0 else 1.0


## The kill line: the draw would fell the targeted body.
func kill_reached() -> bool:
	return ki > 0.0 and draw_damage() >= target_hp()


## HP at or below which phase k (1-based past the first) begins.
func phase_threshold(k: int) -> float:
	return foe_max_hp * (_foe.phase_count - k) / _foe.phase_count


func target_hp() -> float:
	return bodies.hp[bodies.target]


func is_evasive() -> bool:
	return _dodge_start <= clock and clock <= _evasive_until


func is_locked() -> bool:
	return clock < _lockout_until


func dodge_cooldown_left() -> float:
	return maxf(0.0, _dodge_ready_at - clock)


func draw_elapsed() -> float:
	return clock - _draw_started_at


func is_over() -> bool:
	return state == State.WON or state == State.LOST


# --- Scheduling ---


## Handles the earliest moment strictly before target. Returns false when there is none.
func _step(target: float) -> bool:
	var when: float = target
	var moment: Moment = Moment.NONE
	var strike: DuelStrike = null
	if state == State.FIGHTING and _next_phrase_at < when:
		when = _next_phrase_at
		moment = Moment.PHRASE
	if state == State.DRAWING:
		var damage_at: float = _draw_started_at + Tuning.DRAW_DAMAGE_DELAY
		var end_at: float = _draw_started_at + Tuning.DRAW_CINEMATIC_DURATION
		if not _draw_damage_done and damage_at < when:
			when = damage_at
			moment = Moment.DRAW_DAMAGE
		elif end_at < when:
			when = end_at
			moment = Moment.DRAW_END
	for s: DuelStrike in strikes:
		if s.resolved:
			continue
		var at: float = s.impact_time if not s.impact_checked else s.impact_time + _good_window()
		if at < when:
			when = at
			moment = Moment.LATE if s.impact_checked else Moment.IMPACT
			strike = s
	if moment == Moment.NONE:
		return false
	clock = when
	match moment:
		Moment.PHRASE:
			_start_phrase()
		Moment.IMPACT:
			_impact(strike)
		Moment.LATE:
			_late(strike)
		Moment.DRAW_DAMAGE:
			_land_draw()
		Moment.DRAW_END:
			_end_draw()
	return true


## A strike past its window: a charm may parry it by itself (never a red), else it hits.
func _late(strike: DuelStrike) -> void:
	var at_line: bool = kill_reached()
	_resolve(strike)
	if state == State.FIGHTING and not strike.red and _mods.auto_parries(streak):
		_parry(strike, false, at_line, DuelEvent.Cause.AUTO)
		return
	var cause: DuelEvent.Cause = DuelEvent.Cause.RED if strike.red else DuelEvent.Cause.LATE
	DuelOutcomes.hit(self, cause, strike.id)


func _start_phrase() -> void:
	var gap: float = _rng.randf_range(_foe.gap_min, _foe.gap_max)
	var offsets: PackedFloat64Array = _foe.phrases[_rng.randi_range(0, _foe.phrases.size() - 1)]
	var damage: float = (
		Tuning.STRIKE_BASE_DAMAGE
		* pow(Tuning.STRIKE_DAMAGE_GROWTH, _foe.foe_index)
		* _foe.strike_scale
	)
	var last_impact: float = clock
	strikes = strikes.filter(func(s: DuelStrike) -> bool: return not s.resolved)
	for offset: float in offsets:
		var red: bool = _rng.randf() < _foe.red_chance
		var impact: float = clock + _foe.lead + offset
		var strike: DuelStrike = DuelStrike.new(_next_strike_id, impact, _foe.lead, red, damage)
		strike.body = bodies.take_turn()
		strikes.append(strike)
		_next_strike_id += 1
		last_impact = maxf(last_impact, impact)
	_next_phrase_at = last_impact + gap
	_emit(DuelEvent.new(DuelEvent.Type.PHRASE_START))


func _impact(strike: DuelStrike) -> void:
	strike.impact_checked = true
	if is_evasive():
		_resolve(strike)
		if strike.red:
			ki *= _mods.red_dodge_mult
		_emit(DuelEvent.new(DuelEvent.Type.DODGED, DuelEvent.Cause.NONE, strike.id))


## The draw hits only the body targeted at the press; damage past its HP is wasted.
func _land_draw() -> void:
	_draw_damage_done = true
	var damage: float = _draw_pot * _mods.draw_mult * _draw_omen
	var hit: int = _draw_target
	var heal: int = mini(_mods.kill_heal(damage, bodies.hp[hit]), hero_max_hp - hero_hp)
	if heal > 0:
		hero_hp += heal
		var healed: DuelEvent = DuelEvent.new(DuelEvent.Type.HERO_HEAL)
		healed.amount = heal
		_emit(healed)
	var excess: float = bodies.hit(hit, damage)
	_draw_pot = 0.0
	foe_hp = bodies.total()
	var event: DuelEvent = DuelEvent.new(DuelEvent.Type.DRAW_DAMAGE)
	event.amount = damage
	event.body = hit
	_emit(event)
	if foe_hp <= 0.0:
		_foe_killed = true
		_gold = _mods.overkill_gold(_foe.rank, excess, bodies.max_hp)
	elif not bodies.alive(hit):
		_fell_body(hit)


## One body of several fell: its pending strikes go (the survivor is already the target).
func _fell_body(body: int) -> void:
	for s: DuelStrike in strikes:
		if s.body == body and not s.resolved:
			_resolve(s)
	var event: DuelEvent = DuelEvent.new(DuelEvent.Type.BODY_DEFEATED)
	event.body = body
	_emit(event)


func _end_draw() -> void:
	_emit(DuelEvent.new(DuelEvent.Type.DRAW_END))
	if _foe_killed:
		state = State.WON
		hero_hp = mini(hero_max_hp, hero_hp + Tuning.DUEL_WIN_HEAL)
		var won: DuelEvent = DuelEvent.new(DuelEvent.Type.FOE_DEFEATED)
		won.gold = _gold
		_emit(won)
		return
	_change_phases()
	state = State.FIGHTING
	_next_phrase_at = maxf(_next_phrase_at, clock + Tuning.DRAW_NEXT_PHRASE_DELAY)


## Every threshold the surviving foe's HP is now at or below moves it on a phase and heals it.
## Thresholds are counted from HP after the draw, before any heal, and never re-arm.
func _change_phases() -> void:
	var reached: int = phase
	while reached + 1 < _foe.phase_count and foe_hp <= phase_threshold(reached + 1):
		reached += 1
	while phase < reached:
		phase += 1
		var change: DuelEvent = DuelEvent.new(DuelEvent.Type.PHASE_CHANGE)
		change.phase = phase
		_emit(change)
		var heal: DuelEvent = DuelEvent.new(DuelEvent.Type.HEAL)
		heal.amount = bodies.heal(bodies.target, foe_max_hp * _foe.phase_heal)
		foe_hp = bodies.total()
		_emit(heal)


## Resolving a strike also retargets to its body, except during a draw (locked at the press).
func _resolve(strike: DuelStrike) -> void:
	strike.resolved = true
	strike.resolved_at = clock
	if state != State.DRAWING:
		bodies.note_resolved(strike.body, strike.id, clock)


func _reset_streak() -> void:
	streak = 0
	_perfects_in_streak = 0


func _good_window() -> float:
	return _mods.good_window()


func _emit(event: DuelEvent) -> void:
	_events.append(event)
