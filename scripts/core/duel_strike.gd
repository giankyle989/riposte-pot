class_name DuelStrike
extends RefCounted
## One foe strike. It shows its tell at impact_time - lead and travels to the parry ring.

var id: int = 0
var impact_time: float = 0.0
var lead: float = 0.0
var red: bool = false
var damage: float = 0.0
var resolved: bool = false
## True once the clock has passed impact_time (the dodge check has run).
var impact_checked: bool = false
## Duel clock when the strike was resolved (parried, dodged or landed).
var resolved_at: float = 0.0
var parried: bool = false
## Which of the foe's bodies made the strike (Twin Kunoichi); 0 for a single foe.
var body: int = 0


func _init(strike_id: int, impact: float, travel: float, is_red: bool, dmg: float) -> void:
	id = strike_id
	impact_time = impact
	lead = travel
	red = is_red
	damage = dmg


## 0 when the tell shows, 1 at impact. Can exceed 1 after impact.
func progress(clock: float) -> float:
	return 1.0 - (impact_time - clock) / lead
