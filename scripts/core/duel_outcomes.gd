class_name DuelOutcomes
extends RefCounted
## What a whiff and a hit do to a duel (PROJECT_CONTEXT "The duel"): lockout, bust, HP loss and a
## cancelled draw. Static, so the model holds no reference back to itself; the duel's state stays
## in DuelModel.


static func whiff(m: DuelModel) -> void:
	m._lockout_until = m.clock + Tuning.WHIFF_LOCKOUT
	m._reset_streak()
	var cause: DuelEvent.Cause = DuelEvent.Cause.NONE
	for s: DuelStrike in m.strikes:
		if not s.resolved and s.impact_time > m.clock:
			cause = DuelEvent.Cause.EARLY
	var event: DuelEvent = DuelEvent.new(DuelEvent.Type.WHIFF, cause)
	var kept: float = m.ki * m._foe.whiff_pot_mult
	event.amount = m.ki - kept
	m.ki = kept
	m._emit(event)


static func hit(m: DuelModel, cause: DuelEvent.Cause, strike_id: int) -> void:
	m._reset_streak()
	var drawing: bool = m.state == DuelModel.State.DRAWING and not m._draw_damage_done
	var pot: float = m._draw_pot if drawing else m.ki
	var event: DuelEvent
	var kept: float = 0.0
	# Five-Fold: the duel's first HP-costing hit costs its set HP, which no charm lowers.
	var omen_hit: bool = m._mods.first_hit_hp > 0 and m._hp_hits == 0
	m._hp_hits += 1
	if pot > 0.0:
		event = DuelEvent.new(DuelEvent.Type.BUST, cause, strike_id)
		kept = pot * m._mods.bust_keep
		event.amount = pot - kept
		event.hp_lost = m._mods.bust_hp(m._foe.bust_hp_loss, m._busts == 0)
		if omen_hit:
			event.hp_lost = m._mods.first_hit_hp + m._mods.bust_hp_add
		m._busts += 1
	else:
		event = DuelEvent.new(DuelEvent.Type.HIT, cause, strike_id)
		event.hp_lost = m._mods.first_hit_hp if omen_hit else Tuning.HIT_HP_LOSS
		event.amount = event.hp_lost
	m.hero_hp -= event.hp_lost
	m._emit(event)
	if drawing:
		_cancel_draw(m)
	m.ki = kept
	if m.hero_hp <= 0:
		m.hero_hp = 0
		m.state = DuelModel.State.LOST
		m._emit(DuelEvent.new(DuelEvent.Type.HERO_DEFEATED))


static func _cancel_draw(m: DuelModel) -> void:
	m._draw_pot = 0.0
	m.state = DuelModel.State.FIGHTING
	m._next_phrase_at = maxf(m._next_phrase_at, m.clock + Tuning.DRAW_NEXT_PHRASE_DELAY)
	m._emit(DuelEvent.new(DuelEvent.Type.DRAW_CANCELLED))
