class_name FoeBodies
extends RefCounted
## The foe's bodies and which one a draw would hit. One body for most foes; the Twin Kunoichi
## has two that share its HP evenly, take turns to strike, and are hit one at a time.

## HP of each body, each starting at max_hp.
var hp: Array[float] = []
var max_hp: float = 0.0
## The body a draw would hit: the one whose strike resolved last (body 0 until then).
var target: int = 0

var _next: int = 0
var _target_strike_id: int = -1
var _target_at: float = -INF


func _init(total_hp: float, count: int) -> void:
	var n: int = maxi(1, count)
	max_hp = total_hp / n
	for i: int in n:
		hp.append(max_hp)


func total() -> float:
	var sum: float = 0.0
	for value: float in hp:
		sum += value
	return sum


func alive(body: int) -> bool:
	return hp[body] > 0.0


## The next living body in turn; turns carry across phrases.
func take_turn() -> int:
	for i: int in hp.size():
		var body: int = _next
		_next = (_next + 1) % hp.size()
		if alive(body):
			return body
	return 0


## A strike of this body resolved at this time. Same moment: the higher strike id wins.
func note_resolved(body: int, strike_id: int, at: float) -> void:
	if not alive(body):
		return
	if at > _target_at or strike_id > _target_strike_id:
		target = body
		_target_at = at
		_target_strike_id = strike_id


## Heals one body up to max_hp and returns the HP actually restored.
func heal(body: int, amount: float) -> float:
	var restored: float = minf(amount, max_hp - hp[body])
	hp[body] += restored
	return restored


## Deals damage to one body and returns the excess past its HP (negative if it survives).
## Damage past a body's HP is wasted; when it falls, a living body becomes the target.
func hit(body: int, damage: float) -> float:
	var excess: float = damage - hp[body]
	hp[body] = maxf(0.0, hp[body] - damage)
	if not alive(body):
		for i: int in hp.size():
			if alive(i):
				target = i
				break
	return excess
