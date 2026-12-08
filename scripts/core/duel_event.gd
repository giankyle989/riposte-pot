class_name DuelEvent
extends RefCounted
## Something that happened in the duel. The view plays effects from these and never
## re-derives outcomes (docs/ARCHITECTURE.md, "Events").

enum Type {
	PHRASE_START,
	PARRY_GOOD,
	PARRY_PERFECT,
	SLOWMO,
	WHIFF,
	LOCKED,
	DODGE,
	DODGED,
	HIT,
	BUST,
	DRAW_START,
	DRAW_DAMAGE,
	DRAW_END,
	DRAW_CANCELLED,
	FOE_DEFEATED,
	HERO_DEFEATED,
	## One twin fell and the duel goes on (Twin Kunoichi).
	BODY_DEFEATED,
}

## Why a whiff, hit or bust happened, so the player always knows.
enum Cause { NONE, EARLY, LATE, RED }

var type: Type
var cause: Cause = Cause.NONE
## The strike involved, or -1.
var strike_id: int = -1
## Ki after a parry, Ki lost in a bust or a whiff, damage dealt by a draw, or HP lost in a hit.
var amount: float = 0.0
## The body hit by DRAW_DAMAGE or felled by BODY_DEFEATED.
var body: int = 0
## HP lost to a HIT or BUST.
var hp_lost: int = 0
## Gold paid by FOE_DEFEATED.
var gold: int = 0


func _init(event_type: Type, event_cause: Cause = Cause.NONE, id: int = -1) -> void:
	type = event_type
	cause = event_cause
	strike_id = id
